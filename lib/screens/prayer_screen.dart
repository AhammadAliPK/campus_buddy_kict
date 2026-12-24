import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'George Town'];
  static const _cityKey = 'prayer_city';

  final _service = PrayerService();
  String _city = _cities.first; // screen state remembers the choice
  // in a FIELD: one request, not one per build
  late Future<PrayerTimes> _future;

  // week 10: one player kept in the State, never created in build().
  final _player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _future = _loadSavedCity();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  // Fetch, then one chime -- only when fresh data has just arrived.
  Future<PrayerTimes> _fetch(String city) async {
    final times = await _service.fetchTimes(city);
    _player.play(AssetSource('sounds/bell.mp3'));
    return times;
  }

  // Stretch: restore the city chosen last time, then fetch its times.
  Future<PrayerTimes> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_cityKey);
    if (mounted && _cities.contains(saved)) setState(() => _city = saved!);
    return _fetch(_city);
  }

  Future<void> _selectCity(String city) async {
    setState(() {
      _city = city;
      _future = _fetch(city);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city);
  }

  void _reload() => setState(() {
    _future = _fetch(_city);
  });

  // Homework: rows pinned to the top, newest first.
  final List<String> _pinned = [];

  void _togglePin(String name) => setState(() {
    if (!_pinned.remove(name)) _pinned.insert(0, name);
  });

  // week 9: stay busy until the new data (or error) is back.
  Future<void> _refresh() async {
    _reload();
    try {
      await _future;
    } catch (_) {
      // The FutureBuilder already shows the error screen.
    }
  }

  /// 'HH:MM' -> minutes since midnight, or null if it isn't a time ('--').
  static int? _minutes(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: DropdownButton<String>(
              value: _city,
              isExpanded: true,
              items: [
                for (final c in _cities)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (c) => _selectCity(c!),
            ),
          ),
          Expanded(
            child: FutureBuilder<PrayerTimes>(
              future: _future,
              builder: (context, snapshot) {
                // 1. still waiting -> spinner
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                // 2. failed -> icon + message + Retry
                if (snapshot.hasError) {
                  return Center(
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
                  );
                }
                // 3. success -> the list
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

                // Step 7: the first row still ahead of "now" is the next prayer.
                final now = DateTime.now();
                final nowMin = now.hour * 60 + now.minute;
                final nextIndex = rows.indexWhere((r) {
                  final m = _minutes(r.$2);
                  // Imsak and Sunset are markers, not prayers: never highlight them.
                  if (r.$1 == 'Imsak' || r.$1 == 'Sunset') return false;
                  return m != null && m > nowMin;
                });

                // Step 8 (bonus): "Asr in 2h 15m".
                String? countdown;
                if (nextIndex != -1) {
                  final diff = _minutes(rows[nextIndex].$2)! - nowMin;
                  countdown =
                      '${rows[nextIndex].$1} in ${diff ~/ 60}h ${diff % 60}m';
                }

                final scheme = Theme.of(context).colorScheme;
                final timeStyle = Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold);

                // Remember the next prayer by name: pinning changes the order.
                final nextName = nextIndex == -1 ? null : rows[nextIndex].$1;
                final ordered = [
                  for (final p in _pinned) rows.firstWhere((r) => r.$1 == p),
                  ...rows.where((r) => !_pinned.contains(r.$1)),
                ];

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Text(
                              '${times.gregorianDate} · Malaysia method',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (countdown != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                countdown,
                                style: TextStyle(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      for (final (name, time, icon) in ordered)
                        Dismissible(
                          key: ValueKey(name),
                          direction: DismissDirection.startToEnd,
                          background: Container(
                            color: scheme.secondaryContainer,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 24),
                            child: const Icon(Icons.push_pin),
                          ),
                          // Pin (or unpin), then return false: the row stays.
                          confirmDismiss: (_) async {
                            _togglePin(name);
                            return false;
                          },
                          child: Card(
                            elevation: name == nextName ? 1 : 0,
                            color: name == nextName
                                ? scheme.primaryContainer
                                : Colors.transparent,
                            child: ListTile(
                              leading: Icon(
                                _pinned.contains(name) ? Icons.push_pin : icon,
                              ),
                              title: Text(name),
                              subtitle: name == nextName
                                  ? const Text('Next prayer')
                                  : null,
                              trailing: Text(time, style: timeStyle),
                            ),
                          ),
                        ),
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
