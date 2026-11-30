class PrayerTimes {
  final String fajr, sunrise, dhuhr, asr, maghrib, isha;
  final String imsak, sunset; // ← NEW (homework 2)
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
    // "05:50 (MYT)" → "05:50", and a missing key → "—" instead of a crash
    String t(String key) => (timingsJson[key] as String?)?.split(' ')[0] ?? '—';
    return PrayerTimes(
      fajr: t('Fajr'),
      sunrise: t('Sunrise'),
      dhuhr: t('Dhuhr'),
      asr: t('Asr'),
      maghrib: t('Maghrib'),
      isha: t('Isha'),
      imsak: t('Imsak'),
      sunset: t('Sunset'),
      gregorianDate: gregorianDate,
    );
  }
}
