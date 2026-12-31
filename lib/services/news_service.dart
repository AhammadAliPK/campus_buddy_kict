import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/news_item.dart';

class NewsService {
  static String get baseUrl {
    const override = String.fromEnvironment('API_URL');

    if (override.isNotEmpty) return override;
    if (kIsWeb) return 'http://127.0.0.1:3000';

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }

    return 'http://localhost:3000';
  }

  Future<List<NewsItem>> list() async {
    final response = await http
        .get(Uri.parse('$baseUrl/news'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}');
    }

    final data = jsonDecode(response.body) as List<dynamic>;

    final items = data
        .map((e) => NewsItem.fromJson(e as Map<String, dynamic>))
        .toList();

    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<NewsItem> add(NewsItem item) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/news'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'title': item.title,
            'body': item.body,
            'author': item.author,
            'createdAt': DateTime.now().toUtc().toIso8601String(),
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 201) {
      throw Exception('HTTP ${response.statusCode}');
    }

    return NewsItem.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<void> delete(int id) async {
    final response = await http
        .delete(Uri.parse('$baseUrl/news/$id'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('HTTP ${response.statusCode}');
    }
  }
}
