class PrayerTimes {
  final String fajr, imsak, sunrise, dhuhr, asr, maghrib, sunset, isha;
  final String gregorianDate;

  const PrayerTimes({
    required this.fajr,
    required this.imsak,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.sunset,
    required this.isha,
    required this.gregorianDate,
  });

  factory PrayerTimes.fromJason(
    Map<String, dynamic> timingsJson,
    String gregorianDate,
  ) {
    String t(String key) => (timingsJson[key] as String?)?.split(' ')[0] ?? '-';
    return PrayerTimes(
      fajr: t('Fajr'),
      imsak: t('Imsak'),
      sunrise: t('Sunrise'),
      dhuhr: t('Dhuhr'),
      asr: t('Asr'),
      maghrib: t('Maghrib'),
      sunset: t('Sunset'),
      isha: t('Isha'),
      gregorianDate: gregorianDate,
    );
  }
}
