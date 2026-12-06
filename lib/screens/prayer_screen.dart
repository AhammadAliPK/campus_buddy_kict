import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];
const _cityKey = 'prayer_city';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  String _city = _cities.first;
  late Future<PrayerTimes> _future;
  final List<String> _pinned = []; // ← NEW (HW 1): pinned row names, newest pin first

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(_city);
    _loadSavedCity();
  }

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

  Future<void> _changeCity(String? city) async {
    if (city == null || city == _city) return;
    setState(() {
      _city = city;
      _future = _service.fetchTimes(_city);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city);
  }

  // ← NEW (HW 1): swipe right pins a row to the top; swipe a pinned row again to unpin
  void _togglePin(String name) => setState(() {
        if (_pinned.remove(name)) return; // was pinned -> unpin
        _pinned.insert(0, name);
      });

  void _reload() => setState(() {
        _future = _service.fetchTimes(_city);
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Prayer times · $_city'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: Column(
        children: [
          Padding(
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
                final rows = [
                  ('Imsak', times.imsak, Icons.bedtime),
                  ('Fajr', times.fajr, Icons.nightlight),
                  ('Sunrise', times.sunrise, Icons.wb_sunny),
                  ('Dhuhr', times.dhuhr, Icons.wb_sunny),
                  ('Asr', times.asr, Icons.wb_cloudy),
                  ('Sunset', times.sunset, Icons.wb_twilight),
                  ('Maghrib', times.maghrib, Icons.brightness_3),
                  ('Isha', times.isha, Icons.dark_mode),
                ];
                // ← NEW (HW 1): pinned rows first (in pin order), then the rest
                final ordered = [
                  for (final n in _pinned) ...rows.where((r) => r.$1 == n),
                  ...rows.where((r) => !_pinned.contains(r.$1)),
                ];
                return RefreshIndicator(
                  onRefresh: () async {
                    _reload(); // fetch again — same as the refresh button
                    await _future; // spinner stays until data/error is back
                  },
                  child: ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          '${times.gregorianDate} · Malaysia method',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      for (final (name, time, icon) in ordered)   // ← CHANGED (HW 1): was rows
                        Dismissible(                              // ← NEW (HW 1)
                          key: ValueKey(name),
                          direction: DismissDirection.startToEnd, // swipe left -> right
                          background: Container(
                            color: Colors.teal.shade400,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 24),
                            child: Icon(
                              _pinned.contains(name)
                                  ? Icons.push_pin_outlined
                                  : Icons.push_pin,
                              color: Colors.white,
                            ),
                          ),
                          confirmDismiss: (_) async {
                            _togglePin(name);
                            return false; // never remove the row, just move it
                          },
                          child: ListTile(
                            leading: Icon(icon),
                            title: Text(name),
                            subtitle: _pinned.contains(name)    // ← NEW (HW 1)
                                ? const Text('Pinned')
                                : null,
                            trailing: Text(
                              time,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),                                        // ← NEW (HW 1)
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