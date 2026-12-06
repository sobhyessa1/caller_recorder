/// Represents a saved phone call recording and its metadata.
class CallRecording {
  const CallRecording({
    this.id,
    required this.contactName,
    required this.contactNumber,
    required this.durationSeconds,
    required this.timestamp,
    required this.filePath,
    required this.fileSizeBytes,
  });

  final int? id;
  final String contactName;
  final String contactNumber;
  final int durationSeconds;
  final DateTime timestamp;
  final String filePath;
  final int fileSizeBytes;

  String get displayTitle =>
      contactName.isNotEmpty ? contactName : contactNumber;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'contact_name': contactName,
      'contact_number': contactNumber,
      'duration_seconds': durationSeconds,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'file_path': filePath,
      'file_size_bytes': fileSizeBytes,
    };
  }

  factory CallRecording.fromMap(Map<String, dynamic> map) {
    return CallRecording(
      id: map['id'] as int?,
      contactName: (map['contact_name'] as String?) ?? '',
      contactNumber: (map['contact_number'] as String?) ?? 'Unknown',
      durationSeconds: (map['duration_seconds'] as int?) ?? 0,
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (map['timestamp'] as int?) ?? 0,
      ),
      filePath: (map['file_path'] as String?) ?? '',
      fileSizeBytes: (map['file_size_bytes'] as int?) ?? 0,
    );
  }

  CallRecording copyWith({
    int? id,
    String? contactName,
    String? contactNumber,
    int? durationSeconds,
    DateTime? timestamp,
    String? filePath,
    int? fileSizeBytes,
  }) {
    return CallRecording(
      id: id ?? this.id,
      contactName: contactName ?? this.contactName,
      contactNumber: contactNumber ?? this.contactNumber,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      timestamp: timestamp ?? this.timestamp,
      filePath: filePath ?? this.filePath,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
    );
  }
}

