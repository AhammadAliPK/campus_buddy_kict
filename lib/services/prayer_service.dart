import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:campus_buddy_kict/models/prayer_times.dart';

class PrayerService {
  static const _baseUrl = 'https://api.aladhan.com/v1';

  Future<PrayerTimes> fetchKlTimes() => fetchTimes('Kuala Lumpur');

  // Homework 1: the city is now a parameter (Uri.encodeComponent turns
  // the space in "Kuala Lumpur" into %20, same as the URL above had).
  Future<PrayerTimes> fetchTimes(String city) async {
    final response = await http
        .get(Uri.parse('$_baseUrl/timingsByCity'
            '?city=${Uri.encodeComponent(city)}&country=Malaysia&method=8'))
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
        timings, gregorian['date'] as String? ?? '');
  }
}
