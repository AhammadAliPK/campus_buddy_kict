import 'dart:convert';

import 'package:flutter/foundation.dart'; // <- ADD (Week 13 Step 7)
import 'package:http/http.dart' as http;
import 'package:campus_buddy_kict/models/news_item.dart';

// Week 13 Steps 6-7: the only file that talks to our own server
// (campus-api/, started with json-server).
class NewsService {
  static final baseUrl = _pickBaseUrl();

  // not in the lab: a wrong address would otherwise spin for a long time
  static const _timeout = Duration(seconds: 10);

  static String _pickBaseUrl() {
    const fromEnv = String.fromEnvironment('API_URL');
    if (fromEnv.isNotEmpty) return fromEnv; // --dart-define wins
    if (kIsWeb) return 'http://localhost:3000'; // Chrome: this computer
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'http://localhost:3000'; // iOS simulator: this computer
    }
    return 'http://10.0.2.2:3000'; // Android emulator only
  }

  // GET /news
  Future<List<NewsItem>> list() async {
    final r = await http.get(Uri.parse('$baseUrl/news')).timeout(_timeout);
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    final list = jsonDecode(r.body) as List<dynamic>;
    return list
        .map((e) => NewsItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // POST /news — the server picks the id and answers 201 with the saved item
  Future<NewsItem> add(NewsItem item) async {
    final r = await http
        .post(
          Uri.parse('$baseUrl/news'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'title': item.title,
            'body': item.body,
            'author': item.author,
            // UTC, like the "...Z" times already in db.json
            'createdAt': item.createdAt.toUtc().toIso8601String(),
          }),
        )
        .timeout(_timeout);
    if (r.statusCode != 201) throw Exception('HTTP ${r.statusCode}');
    return NewsItem.fromJson(jsonDecode(r.body) as Map<String, dynamic>);
  }

  // <- ADD (Week 13 HW 1): DELETE /news/:id
  Future<void> delete(int id) async {
    final r = await http
        .delete(Uri.parse('$baseUrl/news/$id'))
        .timeout(_timeout);
    // 404 = someone else already deleted it, so it is gone either way
    if (r.statusCode != 200 && r.statusCode != 404) {
      throw Exception('HTTP ${r.statusCode}');
    }
  }
}

// ---------------------------------------------------------------------------
// Week 13 in-class exercise: "Contract-first thinking" (comments)
//
// Method | Path               | Request fields          | Response          | Status
// -------|--------------------|-------------------------|-------------------|--------------------
// GET    | /news/:id/comments | none                    | array of comments | 200 (404: no such news)
// POST   | /news/:id/comments | text, author, createdAt | the saved comment | 201 (400: bad input,
//        |                    |                         | with id + newsId  |      404: no such news)
//
// A comment: { id, newsId, text, author, createdAt }. The server assigns the
// id and takes newsId from the URL, so the app sends neither.
//
// What worked (json-server 0.17.4, tested with curl): both endpoints work
// with no code once db.json has a "comments" array. GET /news/1/comments
// gives the same result as GET /comments?newsId=1: newsId is the link
// between the two arrays, like a foreign key in SQL.
//
// What surprised me:
//  1. POST stores newsId as text ("1") although the starter comment has the
//     number 1. Filtering still finds both, but Dart code must not use
//     `as int` on it.
//  2. json-server does not check anything: comments for news 99, which does
//     not exist, give 200 [] on GET and 201 on POST, and an empty {} is saved
//     too. The 404 and 400 above need a real server with validation.
//  3. DELETE /news/1 also deleted the comments of news 1.
// ---------------------------------------------------------------------------
