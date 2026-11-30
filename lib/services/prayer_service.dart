import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:campus_buddy_kict/models/prayer_times.dart';

class PrayerService {
  // Homework 1: the cities the dropdown offers (all in Malaysia).
  static const cities = ['Kuala Lumpur', 'Kuantan', 'George Town'];

  /// Homework 1: the city is now a parameter.
  Future<PrayerTimes> fetchTimes(String city) async {
    debugPrint('PrayerService: GET timingsByCity ($city)');

    // 1. request. Uri.https encodes the space in "Kuala Lumpur" for us.
    final uri = Uri.https('api.aladhan.com', '/v1/timingsByCity', {
      'city': city,
      'country': 'Malaysia',
      'method': '8',
    });
    final response =
        await http.get(uri).timeout(const Duration(seconds: 10));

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

  /// The Part 1 method still works: it is just KL.
  Future<PrayerTimes> fetchKlTimes() => fetchTimes('Kuala Lumpur');
}