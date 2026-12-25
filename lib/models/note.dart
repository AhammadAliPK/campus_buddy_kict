// Week 11 Step 2: the whole file is new
class Note {
  final int? id; // null until the database assigns one
  final String title, body;
  final DateTime updatedAt;

  const Note({this.id, required this.title, required this.body,
      required this.updatedAt});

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

  // Checkpoint 1: print() shows the note itself, not "Instance of 'Note'"
  @override
  String toString() => 'Note(id: $id, title: $title, body: $body)';
}
