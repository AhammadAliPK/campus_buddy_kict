// <- ADD — the whole file is new
class NewsItem {
  final int id;
  final String title, body, author;
  final DateTime createdAt;

  const NewsItem({
    required this.id,
    required this.title,
    required this.body,
    required this.author,
    required this.createdAt,
  });

  factory NewsItem.fromJson(Map<String, dynamic> json) => NewsItem(
        id: int.tryParse('${json['id']}') ?? 0,
        title: json['title'] as String,
        body: json['body'] as String? ?? '',
        author: json['author'] as String? ?? 'Admin',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
