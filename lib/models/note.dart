// Week 11 (Step 2): the Note model.
// A database row arrives as Map<String, dynamic> — the same shape
// jsonDecode handed you in Week 8. fromRow turns a row into a Note,
// toRow() the reverse. id is int? because the database hands out ids
// only on insert (null until then).
class Note {
  final int? id; // null until the database assigns one
  final String title, body;
  final DateTime updatedAt;

  const Note({
    this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
  });

  factory Note.fromRow(Map<String, dynamic> row) => Note(
    id: row['id'] as int,
    title: row['title'] as String,
    body: row['body'] as String,
    updatedAt: DateTime.parse(row['updated_at'] as String),
  );

  Map<String, dynamic> toRow() => {
    if (id != null) 'id': id,
    'title': title,
    'body': body,
    'updated_at': updatedAt.toIso8601String(),
  };
}
