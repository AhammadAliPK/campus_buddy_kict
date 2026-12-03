import 'dart:convert';
import 'package:flutter/foundation.dart'; // for debugPrint
import 'package:http/http.dart' as http;
import 'package:campus_buddy_kict/models/prayer_times.dart';

class PrayerService {
  static const _baseUrl = 'https://api.aladhan.com/v1';

  Future<PrayerTimes> fetchKlTimes() async {
    debugPrint('>>> Fetching prayer times...'); // shows each request in the terminal

    // ===== BUG 2 experiment =====
    // CORRECT (with timeout):
    final response = await http
        .get(Uri.parse('$_baseUrl/timingsByCity'
            '?city=Kuala%20Lumpur&country=Malaysia&method=8'))
        .timeout(const Duration(seconds: 10));

    // BUG (no timeout) — to try it: put // in front of the 4 CORRECT lines above,
    // and remove the // from the 3 lines below.
    // final response = await http
    //     .get(Uri.parse('$_baseUrl/timingsByCity'
    //         '?city=Kuala%20Lumpur&country=Malaysia&method=8'));
    // ============================

    if (response.statusCode != 200) {
      throw Exception('API error: ${response.statusCode}');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>;
    final timings = data['timings'] as Map<String, dynamic>;
    final date = data['date'] as Map<String, dynamic>;
    final gregorian = date['gregorian'] as Map<String, dynamic>;

    return PrayerTimes.fromJson(
        timings, gregorian['date'] as String? ?? '');
  }
}