/// Week 11 — one note = one row in the SQLite "notes" table.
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

  /// database row (Map) -> Note
  factory Note.fromRow(Map<String, dynamic> row) => Note(
        id: row['id'] as int,
        title: row['title'] as String,
        body: row['body'] as String,
        updatedAt: DateTime.parse(row['updated_at'] as String),
      );

  /// Note -> database row (Map)
  Map<String, dynamic> toRow() => {
        if (id != null) 'id': id,
        'title': title,
        'body': body,
        'updated_at': updatedAt.toIso8601String(),
      };

  // nicer output for print() in Step 6
  @override
  String toString() => 'Note(id: $id, title: $title)';
}
