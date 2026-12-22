class Note {
  final int? id;
  final String title;
  final String body;
  final String updated;

  const Note({this.id, required this.title, this.body = '', this.updated = ''});

  factory Note.fromRow(Map<String, dynamic> row) => Note(
        id: row['id'] as int,
        title: row['title'] as String,
        body: row['body'] as String? ?? '',
        updated: row['updated'] as String? ?? '',
      );

  Map<String, dynamic> toRow() => {
        if (id != null) 'id': id,
        'title': title,
        'body': body,
        'updated': DateTime.now().toIso8601String(),
      };

  Note copyWith({int? id, String? title, String? body, String? updated}) =>
      Note(
        id: id ?? this.id,
        title: title ?? this.title,
        body: body ?? this.body,
        updated: updated ?? this.updated,
      );
}
