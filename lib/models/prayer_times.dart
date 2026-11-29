class PrayerTimes {
  final String imsak, fajr, sunrise, dhuhr, asr, sunset, maghrib, isha;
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
    // The API sends "05:50 (MYT)" — split(' ')[0] keeps just "05:50".
    // If a key is missing, ?? '—' shows a dash instead of crashing.
    String t(String key) => (timingsJson[key] as String?)?.split(' ')[0] ?? '—';

    return PrayerTimes(
      imsak: t('Imsak'), // Assignment 6 — new
      fajr: t('Fajr'),
      sunrise: t('Sunrise'),
      dhuhr: t('Dhuhr'),
      asr: t('Asr'),
      sunset: t('Sunset'), // Assignment 6 — new
      maghrib: t('Maghrib'),
      isha: t('Isha'),
      gregorianDate: gregorianDate,
    );
  }
}
