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
  final _service = PrayerService();
  late Future<PrayerTimes> _future;

  // Homework 1: the screen state remembers the chosen city
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];
  String _city = 'Kuala Lumpur';

  String? _pinned; // Week 9 homework 1: the row pinned for today (state only)

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(_city); // in a FIELD — see tip below
    _loadSavedCity();
  }

  void _reload() => setState(() {
        _future = _service.fetchTimes(_city);
      });

  // Homework 3 (stretch): remember the city after a restart
  Future<void> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('city');
    if (saved != null && saved != _city && _cities.contains(saved)) {
      setState(() {
        _city = saved;
        _future = _service.fetchTimes(_city);
      });
    }
  }

  Future<void> _pickCity(String city) async {
    setState(() {
      _city = city;
      _future = _service.fetchTimes(_city);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('city', city);
  }

  // Step 7: minutes from now until 'HH:MM', or null if it has already passed
  int? _minutesUntil(String time) {
    final parts = time.split(':');
    if (parts.length < 2) return null; // the '—' fallback
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    final now = DateTime.now();
    final diff = (h * 60 + m) - (now.hour * 60 + now.minute);
    return diff > 0 ? diff : null;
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
          Padding( // Homework 1: the city dropdown
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButton<String>(
              value: _city,
              isExpanded: true,
              items: _cities
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (c) => _pickCity(c!),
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
                  ('Imsak', times.imsak, Icons.bedtime), // Homework 2
                  ('Fajr', times.fajr, Icons.nightlight),
                  ('Sunrise', times.sunrise, Icons.wb_sunny),
                  ('Dhuhr', times.dhuhr, Icons.wb_sunny),
                  ('Asr', times.asr, Icons.wb_cloudy),
                  ('Sunset', times.sunset, Icons.wb_twilight), // Homework 2
                  ('Maghrib', times.maghrib, Icons.brightness_3),
                  ('Isha', times.isha, Icons.dark_mode),
                ];
                // Step 7: the first row still ahead of "now" is the next one
                String? nextName;
                int? nextIn;
                for (final (name, time, _) in rows) {
                  final mins = _minutesUntil(time);
                  if (mins != null) {
                    nextName = name;
                    nextIn = mins;
                    break;
                  }
                }
                // Week 9 homework 1: the pinned row moves to the top
                final pinnedAt = rows.indexWhere((r) => r.$1 == _pinned);
                if (pinnedAt > 0) rows.insert(0, rows.removeAt(pinnedAt));
                // Week 9 Step 1: the whole success branch
                return RefreshIndicator(
                  onRefresh: () async {
                    _reload(); // fetch again — same as the ■ button
                    await _future; // spinner stays until data/error is back
                  },
                  child: ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Text(
                              '${times.gregorianDate} · Malaysia method',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (nextName != null) // Week 8 Step 8 bonus
                              Text('$nextName in ${nextIn! ~/ 60}h ${nextIn % 60}m'),
                          ],
                        ),
                      ),
                      for (final (name, time, icon) in rows)
                        Dismissible( // Week 9 homework 1: swipe right to pin
                          key: ValueKey(name),
                          direction: DismissDirection.startToEnd,
                          background: Container(
                            color: Colors.amber.shade300,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 24),
                            child: const Icon(Icons.push_pin),
                          ),
                          confirmDismiss: (_) async {
                            setState(() => _pinned = name);
                            return false; // row snaps back, now at the top
                          },
                          child: Card( // Week 8 Step 7: coloured Card on the next one
                            color: name == nextName
                                ? Theme.of(context).colorScheme.primaryContainer
                                : Colors.transparent,
                            elevation: name == nextName ? 1 : 0,
                            child: ListTile(
                              leading: Icon(icon),
                              title: Text(name),
                              subtitle: name == _pinned ? const Text('Pinned for today') : null,
                              trailing: Text(
                                time,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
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
