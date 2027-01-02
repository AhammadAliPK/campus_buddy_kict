/// Week 11: one row of the `notes` table.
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

  // A row arrives as Map<String, dynamic> — the same shape as Week 8's JSON.
  // Read by column NAME, never by position.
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
        'updated_at': updatedAt.toIso8601String(), // portable time text
      };

  @override
  String toString() => 'Note($id, $title)';
}
