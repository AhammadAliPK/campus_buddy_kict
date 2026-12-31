// <- ADD (Week 13 Step 6): one news item, as the server's JSON describes it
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
    id: int.tryParse('${json['id']}') ?? 0, // works for 1 and "1"
    title: json['title'] as String,
    body: json['body'] as String? ?? '',
    author: json['author'] as String? ?? 'Admin',
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}
