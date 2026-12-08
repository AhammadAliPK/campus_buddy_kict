import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:campus_buddy_kict/models/prayer_times.dart';

class PrayerService {
  Future<PrayerTimes> fetchTimes(String city) async {
    // 1. request
    final response = await http
        .get(
          Uri.https('api.aladhan.com', '/v1/timingsByCity', {
            'city': city,
            'country': 'Malaysia',
            'method': '8',
          }),
        )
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
    return PrayerTimes.fromJson(timings, gregorian['date'] as String? ?? '');
  }
}
