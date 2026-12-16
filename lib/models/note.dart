/// Week 11 — one note, and how it turns into a database row and back.
/// Same idea as fromJson / toJson in Week 8: a row is a Map.
class Note {
  final int? id; // null until the DB assigns one
  final String title, body;
  final DateTime updatedAt;

  const Note({
    this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
  });

  // row (Map) -> Note. Read every column by NAME, never by position.
  factory Note.fromRow(Map<String, dynamic> row) => Note(
    id: row['id'] as int,
    title: row['title'] as String,
    body: row['body'] as String,
    updatedAt: DateTime.parse(row['updated_at'] as String),
  );

  // Note -> row (Map). No id for a new note: the DB picks one.
  // DateTime is stored as ISO-8601 text — the portable trick.
  Map<String, dynamic> toRow() => {
    if (id != null) 'id': id,
    'title': title,
    'body': body,
    'updated_at': updatedAt.toIso8601String(),
  };
}
