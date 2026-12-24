import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:audioplayers/audioplayers.dart'; 

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  // Homework 1: cities the user can pick
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];
  static const _cityKey = 'city'; // the sticky note's name

  final _service = PrayerService();
  final _player = AudioPlayer();
  late Future<PrayerTimes> _future;
  String _city = 'Kuala Lumpur'; // screen state remembers the choice

  @override
  void initState() {
    super.initState();
    _future = _loadSavedCityThenFetch(); // still in a FIELD
  }

  // Homework 3 (stretch): read the saved city first, then fetch
  Future<PrayerTimes> _loadSavedCityThenFetch() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_cityKey);
    if (saved != null && _cities.contains(saved) && mounted) {
      setState(() => _city = saved); // so the dropdown shows it
    }
    return _service.fetchTimes(_city);
  }

  void _reload() {
    setState(() {
      _future = _service.fetchTimes(_city);
    });
    // Week 10: chime once, when the fresh times have arrived
    _future.then(
      (_) => _player.play(AssetSource('sounds/bell.mp3')),
      onError: (_) {}, // fetch failed -> no chime (the error screen shows instead)
    );
  }

  Future<void> _changeCity(String? city) async {
    if (city == null || city == _city) return;
    setState(() {
      _city = city;
      _future = _service.fetchTimes(city);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city); // Homework 3: remember it
  }

  int? _toMinutes(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  String _formatGap(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }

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
          // Homework 1: city dropdown
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                const Icon(Icons.location_city),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButton<String>(
                    value: _city,
                    isExpanded: true,
                    items: _cities
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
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
                // Homework 2: Imsak and Sunset rows added
                final rows = [
                  ('Imsak', times.imsak, Icons.restaurant),
                  ('Fajr', times.fajr, Icons.nightlight),
                  ('Sunrise', times.sunrise, Icons.wb_sunny),
                  ('Dhuhr', times.dhuhr, Icons.wb_sunny),
                  ('Asr', times.asr, Icons.wb_cloudy),
                  ('Sunset', times.sunset, Icons.wb_twilight),
                  ('Maghrib', times.maghrib, Icons.brightness_3),
                  ('Isha', times.isha, Icons.dark_mode),
                ];

                final now = DateTime.now();
                final nowMinutes = now.hour * 60 + now.minute;

                int nextIndex = -1;
                for (var i = 0; i < rows.length; i++) {
                  final mins = _toMinutes(rows[i].$2);
                  if (mins != null && mins > nowMinutes) {
                    nextIndex = i;
                    break;
                  }
                }

                int gap;
                if (nextIndex == -1) {
                  nextIndex = 0; // after Isha: tomorrow's first row
                  gap = (_toMinutes(rows[0].$2) ?? 0) + 24 * 60 - nowMinutes;
                } else {
                  gap = _toMinutes(rows[nextIndex].$2)! - nowMinutes;
                }
                final nextName = rows[nextIndex].$1;

                return RefreshIndicator(
                    onRefresh: () async {
                      _reload();                // fetch again — same as the n button
                      await _future;            // spinner stays until data/error is back
                    },
                                        child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        // Week 8 countdown strip, now inside the ListView
                        Container(
                          width: double.infinity,
                          color: Theme.of(context).colorScheme.primaryContainer,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            '$nextName in ${_formatGap(gap)}',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            '${times.gregorianDate} · Malaysia method',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        // Week 8 rows with the next-prayer highlight
                        for (var i = 0; i < rows.length; i++)
                          _buildRow(context, rows[i], i == nextIndex),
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

  Widget _buildRow(
      BuildContext context, (String, String, IconData) row, bool isNext) {
    final (name, time, icon) = row;
    final tile = ListTile(
      leading: Icon(icon),
      title: Text(name,
          style: isNext ? const TextStyle(fontWeight: FontWeight.bold) : null),
      subtitle: isNext ? const Text('Next') : null,
      trailing: Text(time,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.bold)),
    );

    if (!isNext) return tile;

    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: tile,
    );
  }
}