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
  static const _cityKey = 'selected_prayer_city';
  static const _cities = [
    'Kuala Lumpur',
    'Kuantan',
    'Batu Pahat',
    'Shah Alam',
  ];

  final _service = PrayerService();
  String _selectedCity = _cities.first;
  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadSavedCityAndFetch();
  }

  Future<PrayerTimes> _loadSavedCityAndFetch() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_cityKey);
    final city = (saved != null && _cities.contains(saved))
        ? saved
        : _selectedCity;

    if (mounted && city != _selectedCity) {
      setState(() => _selectedCity = city);
    }
    return _service.fetchTimes(city);
  }

  Future<void> _onCityChanged(String? newCity) async {
    if (newCity == null || newCity == _selectedCity) return;
    setState(() {
      _selectedCity = newCity;
      _future = _service.fetchTimes(newCity);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, newCity);
  }

  void _reload() => setState(() {
        _future = _service.fetchTimes(_selectedCity);
      });

  int _nextPrayerIndex(List<(String, String, IconData)> rows, DateTime now) {
    final nowMinutes = now.hour * 60 + now.minute;
    for (int i = 0; i < rows.length; i++) {
      final parts = rows[i].$2.split(':');
      if (parts.length != 2) continue;
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null && (h * 60 + m) > nowMinutes) {
        return i;
      }
    }
    return -1;
  }

  String? _countdownText(String name, String time, DateTime now) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;

    final diff = (h * 60 + m) - (now.hour * 60 + now.minute);
    if (diff <= 0) return null;
    final hours = diff ~/ 60;
    final mins = diff % 60;
    return hours > 0 ? '$name in ${hours}h ${mins}m' : '$name in ${mins}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'City',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                DropdownButton<String>(
                  value: _selectedCity,
                  items: _cities
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: _onCityChanged,
                ),
              ],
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
                final rows = [
                  ('Imsak', times.imsak, Icons.bedtime_outlined),
                  ('Fajr', times.fajr, Icons.nightlight),
                  ('Sunrise', times.sunrise, Icons.wb_sunny),
                  ('Dhuhr', times.dhuhr, Icons.wb_sunny),
                  ('Asr', times.asr, Icons.wb_cloudy),
                  ('Sunset', times.sunset, Icons.wb_twilight),
                  ('Maghrib', times.maghrib, Icons.brightness_3),
                  ('Isha', times.isha, Icons.dark_mode),
                ];

                final now = DateTime.now();
                final nextIdx = _nextPrayerIndex(rows, now);
                final countdown = nextIdx != -1
                    ? _countdownText(rows[nextIdx].$1, rows[nextIdx].$2, now)
                    : null;

                return RefreshIndicator(
                  onRefresh: () async {
                    _reload();
                    await _future;
                  },
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 8),
                        child: Column(
                          children: [
                            Text(
                              '${times.gregorianDate} · $_selectedCity',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (countdown != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                countdown,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      for (int index = 0; index < rows.length; index++) ...[
                        Builder(
                          builder: (context) {
                            final (name, time, icon) = rows[index];
                            final isNext = index == nextIdx;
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
                            return isNext
                                ? Card(
                                    color: Theme.of(context).colorScheme.primaryContainer,
                                    child: tile,
                                  )
                                : tile;
                          },
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}