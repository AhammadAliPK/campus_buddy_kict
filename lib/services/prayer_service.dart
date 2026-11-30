import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:campus_buddy_kict/models/prayer_times.dart';

class PrayerService {
  static const _baseUrl = 'https://api.aladhan.com/v1';

  Future<PrayerTimes> fetchKlTimes() async {
    // Printed so Part C can count the requests in the debug console.
    debugPrint('PrayerService: GET timingsByCity (Kuala Lumpur)');

    // 1. request
    final response = await http
        .get(Uri.parse('$_baseUrl/timingsByCity'
            '?city=Kuala%20Lumpur&country=Malaysia&method=8'))
        .timeout(const Duration(seconds: 10));

    // 2. check
    if (response.statusCode != 200) {
      throw Exception('API error: ${response.statusCode}');
    }

    // 3. dig: body -> data -> timings / date -> gregorian
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>;
    final timings = data['timings'] as Map<String, dynamic>;
    final date = data['date'] as Map<String, dynamic>;
    final gregorian = date['gregorian'] as Map<String, dynamic>;
    return PrayerTimes.fromJson(
        timings, gregorian['date'] as String? ?? '');
  }
}