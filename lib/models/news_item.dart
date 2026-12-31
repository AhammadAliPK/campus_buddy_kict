class NewsItem {                                                // describes ONE news item
  final int id;                                                 // its number, chosen by the server
  final String title, body, author;                             // the heading, the text and who posted it
  final DateTime createdAt;                                     // when it was posted

  const NewsItem({required this.id, required this.title,        // the constructor. All five values must be given
      required this.body, required this.author, required this.createdAt}); // the rest of them

  factory NewsItem.fromJson(Map<String, dynamic> json) => NewsItem( // JSON from the server → NewsItem
        id: int.tryParse('${json['id']}') ?? 0,                 // works for both 1 and "1". If it isn't a number, use 0
        title: json['title'] as String,                         // read the title
        body: json['body'] as String? ?? '',                    // read the body. Missing → empty, not a crash
        author: json['author'] as String? ?? 'Admin',           // read the author. Missing → 'Admin'
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') // turn the date text into a DateTime
            ?? DateTime.now(),                                  // missing or wrong → use the time now
      );                                                       
}                                                       