import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import 'host_controller.dart';
import 'models.dart';

class HostScreen extends StatefulWidget {
  const HostScreen({super.key});

  @override
  State<HostScreen> createState() => _HostScreenState();
}

class _HostScreenState extends State<HostScreen> {
  late final HostController controller;
  late final TextEditingController roomServiceController;
  late final TextEditingController hostUserController;
  late final TextEditingController ffmpegController;

  @override
  void initState() {
    super.initState();
    controller = HostController()..addListener(_handleChanged);
    roomServiceController = TextEditingController(text: controller.roomServiceUrl);
    hostUserController = TextEditingController(text: controller.hostUserId);
    ffmpegController = TextEditingController(text: controller.ffmpegBin);
  }

  @override
  void dispose() {
    controller
      ..removeListener(_handleChanged)
      ..dispose();
    roomServiceController.dispose();
    hostUserController.dispose();
    ffmpegController.dispose();
    super.dispose();
  }

  void _handleChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _pickFile() async {
    const typeGroup = XTypeGroup(
      label: 'video',
      extensions: <String>['mp4', 'mkv', 'mov', 'ts', 'm4v', 'webm'],
    );
    final file = await openFile(acceptedTypeGroups: <XTypeGroup>[typeGroup]);
    if (file != null) {
      controller.setSelectedFile(file.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final room = controller.room;

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFF08101D), Color(0xFF121B30)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const _Hero(),
                const SizedBox(height: 20),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        flex: 3,
                        child: Column(
                          children: <Widget>[
                            _SettingsCard(
                              roomServiceController: roomServiceController,
                              hostUserController: hostUserController,
                              ffmpegController: ffmpegController,
                              controller: controller,
                              onPickFile: _pickFile,
                            ),
                            const SizedBox(height: 16),
                            _ActionsCard(controller: controller),
                            const SizedBox(height: 16),
                            Expanded(child: _LogsCard(logs: controller.logs)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: Column(
                          children: <Widget>[
                            _StateCard(controller: controller),
                            const SizedBox(height: 16),
                            _RoomCard(room: room),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Remote Cinema',
          style: theme.textTheme.labelLarge?.copyWith(
            color: const Color(0xFF7AD8FF),
            letterSpacing: 3,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Host Console',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Pick a local file, create a room, and drive FFmpeg publishing without dropping back to the terminal.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: const Color(0xBFDDE7FF),
          ),
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.roomServiceController,
    required this.hostUserController,
    required this.ffmpegController,
    required this.controller,
    required this.onPickFile,
  });

  final TextEditingController roomServiceController;
  final TextEditingController hostUserController;
  final TextEditingController ffmpegController;
  final HostController controller;
  final Future<void> Function() onPickFile;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Source & Connection',
      child: Column(
        children: <Widget>[
          TextField(
            controller: roomServiceController,
            onChanged: controller.updateRoomServiceUrl,
            decoration: const InputDecoration(
              labelText: 'Room Service URL',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: hostUserController,
            onChanged: controller.updateHostUserId,
            decoration: const InputDecoration(
              labelText: 'Host User ID',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: ffmpegController,
            onChanged: controller.updateFfmpegBin,
            decoration: const InputDecoration(
              labelText: 'FFmpeg Binary',
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  controller.selectedFilePath ?? 'No source selected yet.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: onPickFile,
                child: const Text('Choose File'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionsCard extends StatelessWidget {
  const _ActionsCard({required this.controller});

  final HostController controller;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Actions',
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: <Widget>[
          FilledButton(
            onPressed: controller.canCreateRoom ? controller.createRoom : null,
            child: const Text('Create Room'),
          ),
          FilledButton.tonal(
            onPressed: controller.canStartStream ? controller.startStream : null,
            child: const Text('Start Stream'),
          ),
          OutlinedButton(
            onPressed: controller.canStopStream ? controller.stopStream : null,
            child: const Text('Stop Stream'),
          ),
        ],
      ),
    );
  }
}

class _StateCard extends StatelessWidget {
  const _StateCard({required this.controller});

  final HostController controller;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'State',
      child: Column(
        children: <Widget>[
          _FactRow(label: 'Run State', value: controller.runState.name),
          _FactRow(label: 'Source', value: controller.selectedFilePath ?? '-'),
          _FactRow(label: 'Room Service', value: controller.roomServiceUrl),
          _FactRow(label: 'Host User', value: controller.hostUserId),
        ],
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({required this.room});

  final CreatedRoom? room;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Room',
      child: room == null
          ? const Text('Create a room to see transport URLs and sharing info.')
          : Column(
              children: <Widget>[
                _FactRow(label: 'Room ID', value: room!.roomId),
                _FactRow(label: 'Host Session', value: room!.hostSessionId),
                _FactRow(label: 'RTMP Publish', value: room!.transport.publishUrl),
                _FactRow(label: 'WHEP', value: room!.transport.whepUrl),
                _FactRow(label: 'HLS', value: room!.transport.hlsUrl),
              ],
            ),
    );
  }
}

class _LogsCard extends StatelessWidget {
  const _LogsCard({required this.logs});

  final List<String> logs;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Logs',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF08101D),
          borderRadius: BorderRadius.circular(18),
        ),
        child: SingleChildScrollView(
          reverse: true,
          child: SelectableText(
            logs.join('\n'),
            style: const TextStyle(
              fontFamily: 'Consolas',
              height: 1.45,
              color: Color(0xFFE8F0FF),
            ),
          ),
        ),
      ),
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xBFDDE7FF),
                  ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}
