import 'dart:convert';                                          // jsonEncode and jsonDecode
import 'package:flutter/foundation.dart';                       // Step 7: kIsWeb and TargetPlatform, to know what we're running on
import 'package:http/http.dart' as http;                        // http.get and http.post
import 'package:campus_buddy_kict/models/news_item.dart';       // so this file knows what a NewsItem looks like

class NewsService {                                             // the only class that talks to the server
  static final baseUrl = _pickBaseUrl();                        // the server's address, chosen once by the method below

  static String _pickBaseUrl() {                                // Step 7: picks the right address for this device
    const fromEnv = String.fromEnvironment('API_URL');          // an address typed in the flutter run command, if there is one
    if (fromEnv.isNotEmpty) return fromEnv;                     // there is one → use it (needed for a real phone and Step 17)
    if (kIsWeb) return 'http://localhost:3000';                 // a browser runs on the same computer as the server
    if (defaultTargetPlatform == TargetPlatform.iOS) {          // an iPhone simulator?
      return 'http://localhost:3000';                           // it also runs on the same computer
    }
    return 'http://10.0.2.2:3000';                              // Android EMULATOR: its special name for your computer
  }

  Future<List<NewsItem>> list() async {                         // READ: get all the news
    final r = await http.get(Uri.parse('$baseUrl/news'));       // send GET /news and wait. r = the response
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}'); // not 200? Stop with an error, so the screen can show it
    final list = jsonDecode(r.body) as List<dynamic>;           // text → a Dart list, because /news gives [ ]
    return list.map((e) => NewsItem.fromJson(e)).toList();      // turn each item into a NewsItem
  }

  Future<NewsItem> add(NewsItem item) async {                   // WRITE: send one new item
    final r = await http.post(                                  // send a POST and wait
      Uri.parse('$baseUrl/news'),                               // same address as list(), but a different method
      headers: {'Content-Type': 'application/json'},            // stating that "my data is JSON". WITHOUT this: the server can't read it properly
      body: jsonEncode({                                        // Dart map → JSON text
        'title': item.title, 'body': item.body, 'author': item.author, // the three texts
        'createdAt': DateTime.now().toIso8601String(),          // the time now, as text
      }),                                                       // no id here: the server chooses it
    );
    if (r.statusCode != 201) throw Exception('HTTP ${r.statusCode}'); // a POST that worked gives 201, not 200
    return NewsItem.fromJson(jsonDecode(r.body));               // the server sends back the saved item, now with its id
  }
}