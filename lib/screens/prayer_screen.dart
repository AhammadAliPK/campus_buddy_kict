import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  late Future<PrayerTimes> _future;
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];
  String _city = 'Kuala Lumpur';

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(_city);    // in a FIELD — see tip below
  }

  void _reload() => setState(() {
        _future = _service.fetchTimes(_city);
      });

  void _pickCity(String? city) {
    if (city == null) return;
    _city = city;
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times'),
        actions: [
          DropdownButton<String>(
            value: _city,
            items: _cities
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: _pickCity,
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
            ('Imsak', times.imsak, Icons.bedtime),
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Sunset', times.sunset, Icons.wb_twilight),
            ('Isha', times.isha, Icons.dark_mode),
          ];
          final now = DateTime.now();
          final nowMins = now.hour * 60 + now.minute;
          String? nextName;
          int nextMins = 0;
          for (final (name, time, _) in rows) {
            if (!time.contains(':')) continue;
            final h = int.parse(time.split(':')[0]);
            final m = int.parse(time.split(':')[1]);
            if (h * 60 + m > nowMins) {
              nextName = name;
              nextMins = h * 60 + m;
              break;
            }
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(                                     // ← CHANGED: 2 lines now
                  children: [
                    Text('${times.gregorianDate} · Malaysia method',
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(nextName == null                          // ← NEW: Step 8
                        ? 'All prayers done for today'
                        : '$nextName in ${(nextMins - nowMins) ~/ 60}h '
                          '${(nextMins - nowMins) % 60}m'),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (final (name, time, icon) in rows)
                      Card(                                        // ← NEW: Step 7
                        color: name == nextName
                            ? Theme.of(context).colorScheme.primaryContainer
                            : null,
                        child: ListTile(
                        leading: Icon(icon),
                        title: Text(name),
                        trailing: Text(time,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold)),
                    )),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
