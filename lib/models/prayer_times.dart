class PrayerTimes {
  final String fajr;
  final String sunrise;
  final String dhuhr;
  final String asr;
  final String maghrib;
  final String isha;
  final String imsak;
  final String sunset;
  final String gregorianDate;

  const PrayerTimes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.imsak,
    required this.sunset,
    required this.gregorianDate,
  });

  factory PrayerTimes.fromJson(
    Map<String, dynamic> timingsJson,
    String gregorianDate,
  ) {
    String getTime(String key) {
      final value = timingsJson[key];

      if (value is String) {
        return value.split(' ')[0];
      }

      return '—';
    }

    return PrayerTimes(
      fajr: getTime('Fajr'),
      sunrise: getTime('Sunrise'),
      dhuhr: getTime('Dhuhr'),
      asr: getTime('Asr'),
      maghrib: getTime('Maghrib'),
      isha: getTime('Isha'),
      imsak: getTime('Imsak'),
      sunset: getTime('Sunset'),
      gregorianDate: gregorianDate,
    );
  }
}
