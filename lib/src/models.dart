enum HostRunState {
  idle,
  fileSelected,
  roomCreating,
  roomReady,
  streamStarting,
  streaming,
  stopping,
  stopped,
  error,
}

class TransportUrls {
  const TransportUrls({
    required this.publishUrl,
    required this.whepUrl,
    required this.hlsUrl,
  });

  final String publishUrl;
  final String whepUrl;
  final String hlsUrl;

  factory TransportUrls.fromJson(Map<String, dynamic> json) {
    return TransportUrls(
      publishUrl: json['publishUrl'] as String? ?? '',
      whepUrl: json['whepUrl'] as String? ?? '',
      hlsUrl: json['hlsUrl'] as String? ?? '',
    );
  }
}

class CreatedRoom {
  const CreatedRoom({
    required this.roomId,
    required this.hostSessionId,
    required this.transport,
  });

  final String roomId;
  final String hostSessionId;
  final TransportUrls transport;

  factory CreatedRoom.fromJson(Map<String, dynamic> json) {
    return CreatedRoom(
      roomId: json['roomId'] as String? ?? '',
      hostSessionId: json['hostSessionId'] as String? ?? '',
      transport: TransportUrls.fromJson(
        (json['transport'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}
