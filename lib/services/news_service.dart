// <- ADD — the whole file is new
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:campus_buddy_kict/models/news_item.dart';
import 'package:flutter/foundation.dart';   // <- ADD — kIsWeb + platforms

class NewsService {
  static final String baseUrl = _pickBaseUrl(); // <- ADD — emulator -> computer
  static String _pickBaseUrl() {                  // <- ADD
    const fromEnv = String.fromEnvironment('API_URL');
    if (fromEnv.isNotEmpty) return fromEnv;       // --dart-define wins
    if (kIsWeb) return 'http://localhost:3000';   // Chrome: this computer
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'http://localhost:3000';             // iOS simulator: this computer
    }
    return 'http://10.0.2.2:3000';                // Android emulator only
  }

  Future<List<NewsItem>> list() async {
    final r = await http.get(Uri.parse('$baseUrl/news'));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    final list = jsonDecode(r.body) as List<dynamic>;
    return list.map((e) => NewsItem.fromJson(e)).toList();
  }

  Future<NewsItem> add(NewsItem item) async { // <- ADD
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
  }
}
