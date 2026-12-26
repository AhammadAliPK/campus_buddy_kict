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
  static const _cityPrefKey = 'selected_prayer_city';
  static const _cities = [
    'Kuala Lumpur',
    'Kuantan',
    'Shah Alam',
    'George Town',
    'Johor Bahru',
  ];

  final _service = PrayerService();
  String _city = 'Kuala Lumpur';
  PrayerTimes? _latestTimes;
  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _initAndFetch();
  }

  Future<PrayerTimes> _initAndFetch() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCity = prefs.getString(_cityPrefKey);
    if (savedCity != null && _cities.contains(savedCity)) {
      _city = savedCity;
    }
    return _fetchForCity(_city);
  }

  Future<PrayerTimes> _fetchForCity(String city) async {
    final result = await _service.fetchTimes(city: city);
    if (mounted) {
      setState(() => _latestTimes = result);
    }
    return result;
  }

  void _reload() {
    setState(() {
      _latestTimes = null;
      _future = _fetchForCity(_city);
    });
  }

  Future<void> _changeCity(String newCity) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityPrefKey, newCity);
    if (!mounted) return;
    setState(() {
      _city = newCity;
      _latestTimes = null;
      _future = _fetchForCity(newCity);
    });
  }

  List<(String, String, IconData)> _rowsFor(PrayerTimes times) => [
    ('Imsak', times.imsak, Icons.nights_stay),
    ('Fajr', times.fajr, Icons.nightlight),
    ('Sunrise', times.sunrise, Icons.wb_sunny),
    ('Dhuhr', times.dhuhr, Icons.wb_sunny),
    ('Asr', times.asr, Icons.wb_cloudy),
    ('Sunset', times.sunset, Icons.wb_twilight),
    ('Maghrib', times.maghrib, Icons.brightness_3),
    ('Isha', times.isha, Icons.dark_mode),
  ];

  int? _toMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  /// Returns (rowIndex, countdownText) for the next upcoming prayer.
  (int, String?) _nextPrayerInfo(PrayerTimes times) {
    final rows = _rowsFor(times);
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;

    for (var i = 0; i < rows.length; i++) {
      final (name, time, _) = rows[i];
      final targetMin = _toMinutes(time);
      if (targetMin != null && targetMin > nowMin) {
        final diff = targetMin - nowMin;
        final h = diff ~/ 60;
        final m = diff % 60;
        final label = h > 0 ? '$name in ${h}h ${m}m' : '$name in ${m}m';
        return (i, label);
      }
    }

    // Past Isha: compute time until tomorrow's Fajr
    final fajrMin = _toMinutes(times.fajr);
    if (fajrMin != null) {
      final diff = (24 * 60 - nowMin) + fajrMin;
      final h = diff ~/ 60;
      final m = diff % 60;
      return (-1, 'Fajr in ${h}h ${m}m');
    }

    return (-1, null);
  }

  @override
  Widget build(BuildContext context) {
    final nextSummary =
        _latestTimes != null ? _nextPrayerInfo(_latestTimes!).$2 : null;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Prayer times — $_city'),
            if (nextSummary != null)
              Text(
                nextSummary,
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
        ],
      ),
      body: FutureBuilder<PrayerTimes>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.wifi_off, size: 56),
                    const SizedBox(height: 12),
                    Text(
                      'Could not load times\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final times = snapshot.data!;
          final rows = _rowsFor(times);
          final (nextIndex, _) = _nextPrayerInfo(times);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${times.gregorianDate} · Malaysia method',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    DropdownButton<String>(
                      value: _city,
                      items: _cities
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null && v != _city) {
                          _changeCity(v);
                        }
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemCount: rows.length,
                  itemBuilder: (context, index) {
                    final (name, time, icon) = rows[index];
                    final isNext = index == nextIndex;
                    final tile = ListTile(
                      leading: Icon(icon),
                      title: Text(name),
                      trailing: Text(
                        time,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    );
                    if (isNext) {
                      return Card(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        child: tile,
                      );
                    }
                    return tile;
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}