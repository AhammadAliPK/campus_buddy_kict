import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart'; // ← NEW (HW 3)
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

// ← NEW (HW 1): the cities the dropdown offers
const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];
const _cityKey = 'prayer_city'; // ← NEW (HW 3): shared_preferences key

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  String _city = _cities.first; // ← NEW (HW 1): screen state remembers the choice
  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(_city); // ← CHANGED (HW 1)
    _loadSavedCity(); // ← NEW (HW 3)
  }

  // ← NEW (HW 3): after a restart, switch to the city saved last time
  Future<void> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_cityKey);
    if (saved == null || saved == _city || !_cities.contains(saved)) return;
    if (!mounted) return;
    setState(() {
      _city = saved;
      _future = _service.fetchTimes(_city);
    });
  }

  // ← NEW (HW 1 + 3): change city, refetch, and save the choice
  Future<void> _changeCity(String? city) async {
    if (city == null || city == _city) return;
    setState(() {
      _city = city;
      _future = _service.fetchTimes(_city);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city);
  }

  void _reload() => setState(() {
        _future = _service.fetchTimes(_city); // ← CHANGED (HW 1)
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Prayer times · $_city'), // ← CHANGED (HW 1)
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: Column(                                               // ← NEW (HW 1)
        children: [
          Padding(                                                // ← NEW (HW 1)
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                const Icon(Icons.location_city),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButton<String>(
                    value: _city,
                    isExpanded: true,
                    items: [
                      for (final c in _cities)
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: _changeCity,
                  ),
                ),
              ],
            ),
          ),
          Expanded(                                               // ← NEW (HW 1)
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
                final rows = [
                  ('Imsak', times.imsak, Icons.bedtime), // ← NEW (HW 2)
                  ('Fajr', times.fajr, Icons.nightlight),
                  ('Sunrise', times.sunrise, Icons.wb_sunny),
                  ('Dhuhr', times.dhuhr, Icons.wb_sunny),
                  ('Asr', times.asr, Icons.wb_cloudy),
                  ('Sunset', times.sunset, Icons.wb_twilight), // ← NEW (HW 2)
                  ('Maghrib', times.maghrib, Icons.brightness_3),
                  ('Isha', times.isha, Icons.dark_mode),
                ];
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
                          for (final (name, time, icon) in rows)
                            ListTile(
                              leading: Icon(icon),
                              title: Text(name),
                              trailing: Text(time,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold)),
                            ),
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
}