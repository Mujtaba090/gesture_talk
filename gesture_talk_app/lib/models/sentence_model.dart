class Sentence {
  final String? id;
  final String text;
  final DateTime timestamp;
  final String type;
  final List<String> words;

  Sentence({
    this.id,
    required this.text,
    required this.timestamp,
    this.type = 'gesture_generated',
    this.words = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'sentence': text,
      'timestamp': timestamp,
      'type': type,
      'words': words,
    };
  }

  factory Sentence.fromMap(String id, Map<String, dynamic> map) {
    return Sentence(
      id: id,
      text: map['sentence'] ?? '',
      timestamp: (map['timestamp'] as dynamic).toDate(),
      type: map['type'] ?? 'gesture_generated',
      words: List<String>.from(map['words'] ?? []),
    );
  }

  String get formattedDate {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
  }
}
