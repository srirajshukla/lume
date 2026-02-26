class Chunk {
  final int? id;
  final int articleId;
  final int idx;
  final String content; // HTML or Text
  final String? imageUrl;

  Chunk({
    this.id,
    required this.articleId,
    required this.idx,
    required this.content,
    this.imageUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'articleId': articleId,
      'idx': idx,
      'content': content,
      'imageUrl': imageUrl,
    };
  }

  factory Chunk.fromMap(Map<String, dynamic> map) {
    return Chunk(
      id: map['id'],
      articleId: map['articleId'],
      idx: map['idx'],
      content: map['content'],
      imageUrl: map['imageUrl'],
    );
  }
}
