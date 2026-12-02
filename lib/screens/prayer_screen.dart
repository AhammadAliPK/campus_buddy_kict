import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  static const _cityKey = 'prayer_city';

  final _service = PrayerService();
  late Future<PrayerTimes> _future;
  String _city = PrayerService.cities.keys.first;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _future = _loadSavedCityAndFetch(); // in a FIELD — see tip below
    // Re-check "now" every minute so the highlight and countdown stay current.
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  // Reads the city saved last time (if any), then fetches its times.
  Future<PrayerTimes> _loadSavedCityAndFetch() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_cityKey);
    if (saved != null && PrayerService.cities.containsKey(saved) && mounted) {
      setState(() => _city = saved);
    }
    return _service.fetchTimes(_city);
  }

  void _reload() => setState(() {
    _future = _service.fetchTimes(_city);
  });

  Future<void> _changeCity(String? city) async {
    if (city == null || city == _city) return;
    setState(() {
      _city = city;
      _future = _service.fetchTimes(city);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city);
  }

  // 'HH:MM' -> minutes since midnight, or null if the time is missing ('—').
  int? _toMinutes(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  List<(String, String, IconData, bool)> _rows(PrayerTimes times) => [
    // (name, time, icon, isPrayer) — only the 5 prayers can be "next".
    ('Imsak', times.imsak, Icons.bedtime, false),
    ('Fajr', times.fajr, Icons.nightlight, true),
    ('Sunrise', times.sunrise, Icons.wb_sunny, false),
    ('Dhuhr', times.dhuhr, Icons.wb_sunny, true),
    ('Asr', times.asr, Icons.wb_cloudy, true),
    ('Sunset', times.sunset, Icons.wb_twilight, false),
    ('Maghrib', times.maghrib, Icons.brightness_3, true),
    ('Isha', times.isha, Icons.dark_mode, true),
  ];

  // Index of the first prayer still ahead of now, or -1 if all have passed.
  int _nextPrayerIndex(List<(String, String, IconData, bool)> rows) {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;
    for (var i = 0; i < rows.length; i++) {
      final (_, time, _, isPrayer) = rows[i];
      final minutes = _toMinutes(time);
      if (isPrayer && minutes != null && minutes > nowMinutes) return i;
    }
    return -1;
  }

  // "Asr in 2h 15m"
  String _countdown(PrayerTimes times) {
    final rows = _rows(times);
    final i = _nextPrayerIndex(rows);
    if (i == -1) return 'All prayers done for today';
    final (name, time, _, _) = rows[i];
    final now = DateTime.now();
    final diff = _toMinutes(time)! - (now.hour * 60 + now.minute);
    final h = diff ~/ 60;
    final m = diff % 60;
    return h > 0 ? '$name in ${h}h ${m}m' : '$name in ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Prayer times · ${PrayerService.cities[_city]}'),
            // Same _future as the body — no extra request.
            FutureBuilder<PrayerTimes>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox.shrink();
                return Text(_countdown(snapshot.data!),
                  style: Theme.of(context).textTheme.bodySmall);
              },
            ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: DropdownButtonFormField<String>(
              // key forces a rebuild when the saved city is loaded
              key: ValueKey(_city),
              initialValue: _city,
              decoration: const InputDecoration(
                labelText: 'City',
                prefixIcon: Icon(Icons.location_city),
                border: OutlineInputBorder(),
              ),
              items: [
                for (final city in PrayerService.cities.keys)
                DropdownMenuItem(value: city, child: Text(city)),
              ],
              onChanged: _changeCity,
            ),
          ),
          Expanded(
            child: FutureBuilder<PrayerTimes>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.wifi_off, size: 56),
                        const SizedBox(height: 12),
                        Text('Could not load times\n${snapshot.error}',
                        textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _reload,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                final times = snapshot.data!;
                final rows = _rows(times);
                final nextIndex = _nextPrayerIndex(rows);
                final colors = Theme.of(context).colorScheme;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text('${times.gregorianDate} · Malaysia method',
                      style: Theme.of(context).textTheme.titleMedium),
                    ),
                    Expanded(
                      child: ListView(
                        children: [
                          for (final (i, (name, time, icon, _)) in rows.indexed)
                          if (i == nextIndex)
                            Card(
                              color: colors.primaryContainer,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                              child: _row(context, name, time, icon,
                                textColor: colors.onPrimaryContainer),
                            )
                          else
                            _row(context, name, time, icon),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String name, String time, IconData icon,
      {Color? textColor}) {
    return ListTile(
      leading: Icon(icon, color: textColor),
      title: Text(name, style: TextStyle(color: textColor)),
      trailing: Text(time,
      style: Theme.of(context)
      .textTheme
      .titleLarge
      ?.copyWith(fontWeight: FontWeight.bold, color: textColor)),
    );
  }
}
