
class Note {
  final int? id;
  final String title;
  final String body;
  final DateTime updatedAt;

  const Note({
    this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
  });

  // Convert database row into a Note object.
  factory Note.fromRow(Map<String, dynamic> row) {
    return Note(
      id: row['id'] as int,
      title: row['title'] as String,
      body: row['body'] as String,
      updatedAt: DateTime.parse(row['updated_at'] as String),
    );
  }

  // Convert Note object into a database row.
  Map<String, dynamic> toRow() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'body': body,
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
