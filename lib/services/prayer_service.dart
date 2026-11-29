import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:campus_buddy_kict/models/prayer_times.dart';

class PrayerService {
  // Assignment 6 — the cities the user can pick from.
  static const cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];

  Future<PrayerTimes> fetchTimes(String city) async {
    // Printed so Part C can show how many requests fire.
    debugPrint('PrayerService: fetching prayer times for $city...');

    // Uri.https builds the URL and encodes the space in "Kuala Lumpur"
    // as %20 for us — no hand-typed %20 needed.
    final url = Uri.https('api.aladhan.com', '/v1/timingsByCity', {
      'city': city,
      'country': 'Malaysia',
      'method': '8',
    });

    // 1. Request — wait for the answer, but never longer than 10 s.
    final response = await http.get(url).timeout(const Duration(seconds: 10));

    // 2. Check — 200 means OK, anything else is an error.
    if (response.statusCode != 200) {
      throw Exception('API error: ${response.statusCode}');
    }

    // 3. Dig — body -> data -> timings / date -> gregorian, one level at a time.
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>;
    final timings = data['timings'] as Map<String, dynamic>;
    final date = data['date'] as Map<String, dynamic>;
    final gregorian = date['gregorian'] as Map<String, dynamic>;

    return PrayerTimes.fromJson(timings, gregorian['date'] as String? ?? '');
  }
}
