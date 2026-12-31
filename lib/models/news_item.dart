// Week 13 Lab Step 6 — model for one /news object from campus-api.
// Field names match db.json exactly; fromJson decodes defensively
// (string or int id, missing fields -> fallbacks, never a crash).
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
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ??
        DateTime.now(),
  );
}
