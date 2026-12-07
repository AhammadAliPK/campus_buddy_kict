import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:campus_buddy_kict/models/prayer_times.dart';

class PrayerService {
  static const _baseUrl = 'https://api.aladhan.com/v1';

  /// Fetch today's prayer times for [city].
  Future<PrayerTimes> fetchTimes({
    String city = 'Kuala Lumpur',
    String country = 'Malaysia',
    int method = 8,
  }) async {
    final uri = Uri.parse('$_baseUrl/timingsByCity').replace(
      queryParameters: {
        'city': city,
        'country': country,
        'method': '$method',
      },
    );

    final response = await http
        .get(uri)
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('API error: ${response.statusCode}');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>;
    final timings = data['timings'] as Map<String, dynamic>;
    final date = data['date'] as Map<String, dynamic>;
    final gregorian = date['gregorian'] as Map<String, dynamic>;

    return PrayerTimes.fromJson(
      timings,
      gregorian['date'] as String? ?? '',
    );
  }

  Future<PrayerTimes> fetchKlTimes() => fetchTimes();
}
