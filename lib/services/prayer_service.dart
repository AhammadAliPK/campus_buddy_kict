import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:campus_buddy_kict/models/prayer_times.dart';

class PrayerService {
  static const _host = 'api.aladhan.com';

  Future<PrayerTimes> fetchTimes(String city) async {
    // Uri.https percent-encodes the city for us (space -> %20).
    final uri = Uri.https(_host, '/v1/timingsByCity', {
      'city': city,
      'country': 'Malaysia',
      'method': '8',
    });
    final response =
        await http.get(uri).timeout(const Duration(seconds: 10));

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
