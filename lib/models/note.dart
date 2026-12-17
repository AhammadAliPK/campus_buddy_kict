/// A single note stored in the local SQLite database.
class Note {
  /// `null` until the database assigns an id on insert.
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

  factory Note.fromRow(Map<String, dynamic> row) {
    return Note(
      id: row['id'] as int?,
      title: row['title'] as String? ?? '',
      body: row['body'] as String? ?? '',
      updatedAt:
          DateTime.tryParse(row['updated_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toRow() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'body': body,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Note copyWith({int? id, String? title, String? body, DateTime? updatedAt}) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
