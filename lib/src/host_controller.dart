import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

class HostController extends ChangeNotifier {
  HostController();

  static const String _defaultRoomServiceUrl = 'http://127.0.0.1:3000';
  static const String _defaultHostUserId = 'host_local';
  static const String _defaultFfmpegBin = 'ffmpeg';

  final http.Client _httpClient = http.Client();
  final List<String> _logs = <String>['Host app booted'];

  HostRunState runState = HostRunState.idle;
  String roomServiceUrl = _defaultRoomServiceUrl;
  String hostUserId = _defaultHostUserId;
  String ffmpegBin = _defaultFfmpegBin;
  String? selectedFilePath;
  CreatedRoom? room;
  Process? _ffmpegProcess;
  bool _streamReadyNotified = false;

  List<String> get logs => List<String>.unmodifiable(_logs);

  bool get canCreateRoom =>
      selectedFilePath != null &&
      selectedFilePath!.isNotEmpty &&
      runState != HostRunState.roomCreating &&
      runState != HostRunState.streamStarting &&
      runState != HostRunState.streaming &&
      runState != HostRunState.stopping;

  bool get canStartStream =>
      room != null &&
      selectedFilePath != null &&
      runState != HostRunState.streamStarting &&
      runState != HostRunState.streaming &&
      runState != HostRunState.stopping;

  bool get canStopStream =>
      _ffmpegProcess != null &&
      (runState == HostRunState.streamStarting || runState == HostRunState.streaming);

  void updateRoomServiceUrl(String value) {
    roomServiceUrl = value.trim();
  }

  void updateHostUserId(String value) {
    hostUserId = value.trim();
  }

  void updateFfmpegBin(String value) {
    ffmpegBin = value.trim();
  }

  void setSelectedFile(String path) {
    selectedFilePath = path;
    if (runState == HostRunState.idle || runState == HostRunState.stopped) {
      runState = HostRunState.fileSelected;
    }
    _appendLog('Selected file: $path');
    notifyListeners();
  }

  Future<void> createRoom() async {
    if (!canCreateRoom) {
      return;
    }

    runState = HostRunState.roomCreating;
    notifyListeners();
    _appendLog('Creating room via $roomServiceUrl');

    try {
      final response = await _httpClient.post(
        Uri.parse('${_normalizedRoomServiceUrl()}/rooms'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({
          'hostUserId': hostUserId.isEmpty ? _defaultHostUserId : hostUserId,
        }),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'Create room failed: ${response.statusCode} ${response.body}',
        );
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      room = CreatedRoom.fromJson(json);
      runState = HostRunState.roomReady;
      _appendLog('Room created: ${room!.roomId}');
      _appendLog('Publish URL: ${room!.transport.publishUrl}');
      notifyListeners();
    } catch (error) {
      _setError('Create room failed: $error');
    }
  }

  Future<void> startStream() async {
    if (!canStartStream || selectedFilePath == null || room == null) {
      return;
    }

    runState = HostRunState.streamStarting;
    notifyListeners();
    _streamReadyNotified = false;

    final ffmpegArgs = <String>[
      '-re',
      '-stream_loop',
      '-1',
      '-i',
      selectedFilePath!,
      '-c:v',
      'libx264',
      '-preset',
      'veryfast',
      '-b:v',
      '5000k',
      '-maxrate',
      '5000k',
      '-bufsize',
      '10000k',
      '-pix_fmt',
      'yuv420p',
      '-c:a',
      'aac',
      '-b:a',
      '160k',
      '-ar',
      '48000',
      '-ac',
      '2',
      '-f',
      'flv',
      room!.transport.publishUrl,
    ];

    _appendLog('Starting FFmpeg: $ffmpegBin ${ffmpegArgs.join(' ')}');
    notifyListeners();

    try {
      final process = await Process.start(ffmpegBin, ffmpegArgs);
      _ffmpegProcess = process;

      unawaited(process.stdout.transform(utf8.decoder).listen((chunk) {
        _appendLog('[ffmpeg] ${chunk.trimRight()}');
        notifyListeners();
      }).asFuture<void>());

      unawaited(process.stderr.transform(utf8.decoder).listen((chunk) async {
        _appendLog('[ffmpeg] ${chunk.trimRight()}');
        if (!_streamReadyNotified && chunk.contains('Press [q] to stop')) {
          _streamReadyNotified = true;
          await _markStreamReady();
          await _sendPlayback('play', time: 0);
          runState = HostRunState.streaming;
          notifyListeners();
        } else {
          notifyListeners();
        }
      }).asFuture<void>());

      unawaited(process.exitCode.then((code) {
        final wasStreaming = runState == HostRunState.streaming || runState == HostRunState.streamStarting;
        _ffmpegProcess = null;
        if (runState == HostRunState.stopping) {
          runState = HostRunState.stopped;
          _appendLog('FFmpeg stopped cleanly.');
        } else if (wasStreaming) {
          runState = HostRunState.error;
          _appendLog('FFmpeg exited unexpectedly: $code');
        }
        notifyListeners();
      }));
    } catch (error) {
      _setError('Failed to start FFmpeg: $error');
    }
  }

  Future<void> stopStream() async {
    final process = _ffmpegProcess;
    if (process == null) {
      return;
    }

    runState = HostRunState.stopping;
    _appendLog('Stopping FFmpeg...');
    notifyListeners();

    process.kill(ProcessSignal.sigint);

    try {
      await _sendPlayback('stop', time: 0);
    } catch (error) {
      _appendLog('Failed to send stop playback event: $error');
      notifyListeners();
    }
  }

  Future<void> _markStreamReady() async {
    if (room == null) {
      return;
    }

    final response = await _httpClient.post(
      Uri.parse('${_normalizedRoomServiceUrl()}/rooms/${room!.roomId}/stream-ready'),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Mark stream ready failed: ${response.statusCode} ${response.body}',
      );
    }

    _appendLog('Stream marked ready.');
  }

  Future<void> _sendPlayback(String action, {required num time}) async {
    if (room == null) {
      return;
    }

    final response = await _httpClient.post(
      Uri.parse('${_normalizedRoomServiceUrl()}/rooms/${room!.roomId}/playback'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'action': action, 'time': time}),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Playback $action failed: ${response.statusCode} ${response.body}',
      );
    }

    _appendLog('Playback state -> $action');
  }

  String _normalizedRoomServiceUrl() {
    final trimmed = roomServiceUrl.trim();
    return trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed;
  }

  void _appendLog(String message) {
    final ts = DateTime.now().toIso8601String().substring(11, 19);
    _logs.insert(0, '[$ts] $message');
    if (_logs.length > 120) {
      _logs.removeRange(120, _logs.length);
    }
  }

  void _setError(String message) {
    runState = HostRunState.error;
    _appendLog(message);
    notifyListeners();
  }

  @override
  void dispose() {
    _httpClient.close();
    _ffmpegProcess?.kill(ProcessSignal.sigint);
    super.dispose();
  }
}
