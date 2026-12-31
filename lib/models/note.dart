class Note {                                                    // describes ONE note
  final int? id;                                                // its number in the database. ? = null until the database assigns one
  final String title, body;                                     // heading and text
  final DateTime updatedAt;                                     // when it was last saved, used for sorting

  const Note({this.id, required this.title, required this.body, // id is optional. title and body must be given
      required this.updatedAt});                                // date must be given

  factory Note.fromRow(Map<String, dynamic> row) => Note(       // database row → Note
        id: row['id'] as int,                                   // read the id column
        title: row['title'] as String,                          // read the title column
        body: row['body'] as String,                            // read the body column
        updatedAt: DateTime.parse(row['updated_at'] as String), // the date was saved as text, so turn it back into a DateTime
      );                                                        

  Map<String, dynamic> toRow() => {                             // Note → database row
        if (id != null) 'id': id,                               // only include the id if there is one. New notes let the database choose
        'title': title,                                         // goes into the title column
        'body': body,                                           // goes into the body column
        'updated_at': updatedAt.toIso8601String(),              // DateTime → text (SQLite has no date type)
      };                                                        
}                                                               