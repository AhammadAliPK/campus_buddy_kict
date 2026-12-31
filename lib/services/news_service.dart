// Week 13 Lab Steps 6-7 — Campus News API client (GET + POST),
// plus Assignment 10 #1 (DELETE).
//
// The app never opens db.json — this service is the HTTP doorway:
// GET /news to read, POST /news to write, DELETE /news/:id to remove.
// The server (json-server over ../campus-api/db.json) is the only
// program that touches the database.
import 'dart:convert';

import 'package:flutter/foundation.dart'; // <- ADD (Step 7): kIsWeb + platforms
import 'package:http/http.dart' as http;
import 'package:campus_buddy_kict/models/news_item.dart';

class NewsService {
  static final baseUrl = _pickBaseUrl(); // <- UPDATE (Step 7) — was const

  /// Step 7 chooser: --dart-define wins, then per-target defaults.
  /// Chrome/iOS simulator/desktop run on this computer -> localhost;
  /// the Android emulator is a separate fake phone whose private
  /// name for this computer is 10.0.2.2 (it exists ONLY there —
  /// using it on iOS/Chrome spins forever).
  static String _pickBaseUrl() {
    // <- ADD
    const fromEnv = String.fromEnvironment('API_URL');
    if (fromEnv.isNotEmpty) return fromEnv; // --dart-define wins
    if (kIsWeb) return 'http://localhost:3000'; // Chrome: this computer
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000'; // Android emulator only
    }
    // iOS simulator + desktop apps run on this computer too.
    return 'http://localhost:3000';
  }

  Future<List<NewsItem>> list() async {
    final r = await http.get(Uri.parse('$baseUrl/news'));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    final list = jsonDecode(r.body) as List<dynamic>;
    return list.map((e) => NewsItem.fromJson(e)).toList();
  }

  // <- ADD (Step 6 write half): POST one item; the server assigns
  // the id and answers 201 with the stored object.
  Future<NewsItem> add(NewsItem item) async {
    // <- ADD
    final r = await http.post(
      Uri.parse('$baseUrl/news'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'title': item.title,
        'body': item.body,
        'author': item.author,
        'createdAt': DateTime.now().toIso8601String(),
      }),
    );
    if (r.statusCode != 201) throw Exception('HTTP ${r.statusCode}');
    return NewsItem.fromJson(jsonDecode(r.body));
  } // <- ADD

  // Assignment 10 #1: DELETE one item by its server-assigned id.
  Future<void> delete(int id) async {
    final r = await http.delete(Uri.parse('$baseUrl/news/$id'));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
  }
}
