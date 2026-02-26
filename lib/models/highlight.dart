class Highlight {
  final int? id;
  final int articleId;
  final int chunkIdx;
  final String text;
  final String? note;
  final int color;
  final DateTime createdAt;

  Highlight({
    this.id,
    required this.articleId,
    required this.chunkIdx,
    required this.text,
    this.note,
    this.color = 0xFFFFFF00, // Default yellow
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'articleId': articleId,
      'chunkIdx': chunkIdx,
      'text': text,
      'note': note,
      'color': color,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Highlight.fromMap(Map<String, dynamic> map) {
    return Highlight(
      id: map['id'],
      articleId: map['articleId'],
      chunkIdx: map['chunkIdx'],
      text: map['text'],
      note: map['note'],
      color: map['color'],
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}
