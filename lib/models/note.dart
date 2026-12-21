class Note {
  final int? id;
  final String title;
  final String body;
  final DateTime updatedAt;
  final bool pinned;

  const Note({
    this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
    this.pinned = false,
  });

  // Convert a database row into a Note object.
  factory Note.fromRow(Map<String, Object?> row) {
    return Note(
      id: row['id'] as int,
      title: row['title'] as String,
      body: row['body'] as String,
      updatedAt: DateTime.parse(
        row['updated_at'] as String,
      ),
      pinned: row['pinned'] == 1,
    );
  }

  // Convert a Note object into a database row.
  Map<String, Object?> toRow() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'body': body,
      'updated_at': updatedAt.toIso8601String(),
      'pinned': pinned ? 1 : 0,
    };
  }
}