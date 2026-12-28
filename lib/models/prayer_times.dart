/// The prayer times for one day, already decoded from the API's JSON.
class PrayerTimes {
  /// The order used on the screen. Sunrise is included because it marks the
  /// end of the Fajr window, even though it is not one of the five prayers.
  static const List<String> prayerNames = [
    'Fajr',
    'Sunrise',
    'Dhuhr',
    'Asr',
    'Maghrib',
    'Isha',
  ];

  final String city;
  final String date;
  final String hijriDate;
  final Map<String, String> timings;

  const PrayerTimes({
    required this.city,
    required this.date,
    required this.hijriDate,
    required this.timings,
  });

  /// Builds a [PrayerTimes] from the `data` object in the Aladhan response.
  factory PrayerTimes.fromJson(
    Map<String, dynamic> data, {
    required String city,
  }) {
    final timingsJson = data['timings'];
    final dateJson = data['date'];

    if (timingsJson is! Map<String, dynamic> ||
        dateJson is! Map<String, dynamic>) {
      throw const FormatException('The response is missing timings or date.');
    }

    final hijri = dateJson['hijri'];
    final hijriText = hijri is Map<String, dynamic>
        ? '${hijri['day']} ${_monthName(hijri['month'])} ${hijri['year']} AH'
        : '';

    return PrayerTimes(
      city: city,
      date: dateJson['readable'] as String? ?? '',
      hijriDate: hijriText,
      timings: {
        for (final name in prayerNames)
          name: timingsJson[name] is String
              ? (timingsJson[name] as String).split(' ').first
              : '--:--',
      },
    );
  }

  static String _monthName(dynamic month) {
    if (month is Map<String, dynamic>) {
      return month['en'] as String? ?? '';
    }
    return '';
  }
}
