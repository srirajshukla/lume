class Article {
  final int? id;
  final String title;
  final String url;
  final String? imageUrl;
  final int currentChunkIndex;
  final bool isFinished;
  final bool isArchived;

  Article({
    this.id,
    required this.title,
    required this.url,
    this.imageUrl,
    this.currentChunkIndex = 0,
    this.isFinished = false,
    this.isArchived = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'url': url,
      'imageUrl': imageUrl,
      'currentChunkIndex': currentChunkIndex,
      'isFinished': isFinished ? 1 : 0,
      'isArchived': isArchived ? 1 : 0,
    };
  }

  factory Article.fromMap(Map<String, dynamic> map) {
    return Article(
      id: map['id'],
      title: map['title'],
      url: map['url'],
      imageUrl: map['imageUrl'],
      currentChunkIndex: map['currentChunkIndex'],
      isFinished: map['isFinished'] == 1,
      isArchived: map['isArchived'] == 1,
    );
  }
}
