class PrayerTimes {
  final String imsak;
  final String fajr;
  final String sunrise;
  final String dhuhr;
  final String asr;
  final String sunset;
  final String maghrib;
  final String isha;
  final String gregorianDate;

  const PrayerTimes({
    required this.imsak,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.sunset,
    required this.maghrib,
    required this.isha,
    required this.gregorianDate,
  });

  factory PrayerTimes.fromJson(
    Map<String, dynamic> timingsJson,
    String gregorianDate,
  ) {
    String t(String key) {
      final value = timingsJson[key] as String?;
      return value?.split(' ').first ?? '-';
    }

    return PrayerTimes(
      imsak: t('Imsak'),
      fajr: t('Fajr'),
      sunrise: t('Sunrise'),
      dhuhr: t('Dhuhr'),
      asr: t('Asr'),
      sunset: t('Sunset'),
      maghrib: t('Maghrib'),
      isha: t('Isha'),
      gregorianDate: gregorianDate,
    );
  }
}
