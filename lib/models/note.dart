class Note {
  final int? id;
  final String title, body;
  final DateTime updatedAt;
  final bool pinned;

  const Note({
    this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
    this.pinned = false,
  });

  factory Note.fromRow(Map<String, dynamic> row) => Note(
    id: row['id'] as int,
    title: row['title'] as String,
    body: row['body'] as String,
    updatedAt: DateTime.parse(row['updated_at'] as String),
    pinned: (row['pinned'] as int? ?? 0) == 1,
  );

  Map<String, dynamic> toRow() => {
    if (id != null) 'id': id,
    'title': title,
    'body': body,
    'updated_at': updatedAt.toIso8601String(),
    'pinned': pinned ? 1 : 0,
  };
}