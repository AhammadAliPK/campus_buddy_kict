import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'package:campus_buddy_kict/models/prayer_times.dart';

/// A friendly error that the screen can show directly to the user.
class PrayerTimesException implements Exception {
  final String message;

  const PrayerTimesException(this.message);

  @override
  String toString() => message;
}

/// Fetches today's prayer times from the Aladhan API.
class PrayerTimesService {
  const PrayerTimesService._();

  static Future<PrayerTimes> fetch({required String city}) async {
    final uri = Uri.https('api.aladhan.com', '/v1/timingsByCity', {
      'city': city,
      'country': 'Malaysia',
      'method': '3', // Muslim World League
    });

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw PrayerTimesException(
          'The server returned status ${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const PrayerTimesException(
          'The server sent an unexpected response.',
        );
      }

      if (decoded['code'] != 200) {
        throw PrayerTimesException(
          decoded['status']?.toString() ?? 'Could not load prayer times.',
        );
      }

      final data = decoded['data'];
      if (data is! Map<String, dynamic>) {
        throw const PrayerTimesException('The response has no data.');
      }

      return PrayerTimes.fromJson(data, city: city);
    } on TimeoutException {
      throw const PrayerTimesException(
        'The request timed out. Check your internet connection and try again.',
      );
    } on SocketException {
      throw const PrayerTimesException(
        'No internet connection. Connect to a network and try again.',
      );
    } on http.ClientException catch (e) {
      throw PrayerTimesException('Network error: ${e.message}');
    } on FormatException {
      throw const PrayerTimesException(
        'The server sent data the app could not read.',
      );
    }
  }
}
