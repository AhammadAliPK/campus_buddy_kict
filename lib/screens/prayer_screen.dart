import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Homework 1: city name for the API -> short name for the title
const _cities = {'Kuala Lumpur': 'KL', 'Kuantan': 'Kuantan', 'Penang': 'Penang'};
const _cityKey = 'prayer_city'; // Homework 3

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  late Future<PrayerTimes> _future;
  String _city = 'Kuala Lumpur'; // Homework 1: the screen remembers the choice
  String? _pinned; // Week 9 Homework 1: the row pinned to the top for today

  @override // in a FIELD -- see tip below
  void initState() {
    super.initState();
    // Homework 3: read the saved city first, then fetch its times
    _future = _loadCity().then((_) => _service.fetchTimes(_city));
  }

  // Homework 3: the city saved last time (if any)
  Future<void> _loadCity() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_cityKey);
    if (saved != null && mounted) setState(() => _city = saved);
  }

  // Homework 1 + 3: switch city, fetch again, remember it
  Future<void> _changeCity(String city) async {
    setState(() {
      _city = city;
      _future = _service.fetchTimes(_city);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city);
  }

  void _reload() => setState(() {
        _future = _service.fetchTimes(_city);
      });

  // Step 7: the first prayer that is still ahead of "now" (null = all passed)
  (String, String)? _nextPrayer(PrayerTimes times) {
    final now = DateTime.now();
    for (final (name, time) in [
      ('Fajr', times.fajr),
      ('Sunrise', times.sunrise),
      ('Dhuhr', times.dhuhr),
      ('Asr', times.asr),
      ('Maghrib', times.maghrib),
      ('Isha', times.isha),
    ]) {
      final h = int.parse(time.split(':')[0]);
      final m = int.parse(time.split(':')[1]);
      if (h > now.hour || (h == now.hour && m > now.minute)) {
        return (name, time);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Prayer times · ${_cities[_city]}'),
            // Step 8: "Asr in 2h 15m" -- same _future, so no extra request
            FutureBuilder<PrayerTimes>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox.shrink();
                final next = _nextPrayer(snapshot.data!);
                if (next == null) return const SizedBox.shrink();
                final (name, time) = next;
                final now = DateTime.now();
                final h = int.parse(time.split(':')[0]);
                final m = int.parse(time.split(':')[1]);
                final diff = (h * 60 + m) - (now.hour * 60 + now.minute);
                return Text('$name in ${diff ~/ 60}h ${diff % 60}m',
                    style: Theme.of(context).textTheme.bodySmall);
              },
            ),
          ],
        ),
        actions: [
          // Homework 1: pick the city
          DropdownButton<String>(
            value: _city,
            items: [
              for (final MapEntry(key: city, value: short) in _cities.entries)
                DropdownMenuItem(value: city, child: Text(short)),
            ],
            onChanged: (city) {
              if (city != null) _changeCity(city);
            },
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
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
          // Week 9 Homework 1: move the pinned row to the top
          if (_pinned != null) {
            final i = rows.indexWhere((r) => r.$1 == _pinned);
            if (i > 0) rows.insert(0, rows.removeAt(i));
          }
          final next = _nextPrayer(times); // Step 7
          Widget tile(String name, String time, IconData icon) => ListTile(
                leading: Icon(icon),
                title: Text(name),
                trailing: Text(time,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold)),
              );
          return RefreshIndicator(
            // <- UPDATE — replaces Column
            onRefresh: () async {
              _reload(); // fetch again — same as the ↻ button
              await _future; // spinner stays until data/error is back
            },
            child: ListView(
              // <- UPDATE — header moves INSIDE
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${times.gregorianDate} · Malaysia method',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (final (name, time, icon) in rows) // your Week-8 rows — unchanged
                  Dismissible(
                    // Week 9 Homework 1: swipe a row right to pin it to the top
                    key: ValueKey(name),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      color: Colors.teal,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 24),
                      child: const Icon(Icons.push_pin, color: Colors.white),
                    ),
                    confirmDismiss: (_) async {
                      setState(() => _pinned = name);
                      return false; // keep the row — it just moves to the top
                    },
                    child: name == next?.$1
                        ? Card(
                            color: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: tile(name, time, icon),
                          )
                        : tile(name, time, icon),
                  ),
              ],
            ),
          ); // <- UPDATE
        },
      ),
    );
  }
}
