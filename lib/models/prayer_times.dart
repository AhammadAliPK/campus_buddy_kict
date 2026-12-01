class PrayerTimes {                          // blueprint of prayer times for a day
  final String fajr, sunrise, dhuhr, asr, maghrib, isha; // six times prayer times, all text like '05:50'
  final String gregorianDate;                // e.g. '28-11-2026'

  const PrayerTimes({                        // constructor: create a PrayerTimes object with all fields, e.g. PrayerTimes(fajr: '05:50', sunrise: '07:10', ...)
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.gregorianDate,
  });

  factory PrayerTimes.fromJson(Map<String, dynamic> timingsJson,
      String gregorianDate) {                // factory = "build the PrayerTimes object FROM json data"
    String t(String key) =>                  // helper function to look up a prayer time by its name in the JSON, e.g. t('Fajr') → '05:50'
        (timingsJson[key] as String?)        // given a key like 'Fajr', look up the value in the JSON, e.g. '05:50 (MYT)'
            ?.split(' ')[0]                  // '05:50 (MYT)' → ['05:50','(MYT)'] → keep '05:50'
            ?? '—';                          // missing prayer time in the JSON? return '—' instead of crashing
    return PrayerTimes(
      fajr: t('Fajr'),                       // names must match the JSON EXACTLY (capital F!)
      sunrise: t('Sunrise'),
      dhuhr: t('Dhuhr'),
      asr: t('Asr'),
      maghrib: t('Maghrib'),
      isha: t('Isha'),
      gregorianDate: gregorianDate,          // pass the gregorianDate from the API to the PrayerTimes object
    );
  }
}