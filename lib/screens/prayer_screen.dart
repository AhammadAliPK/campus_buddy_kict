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

  @override
  void initState() {
    super.initState();
    _future = _service.fetchKlTimes(); // in a FIELD — see tip below
  }

  void _reload() => setState(() {
        _future = _service.fetchKlTimes();
      });

  List<(String, String, IconData)> _rows(PrayerTimes times) => [
        ('Fajr', times.fajr, Icons.nightlight),
        ('Sunrise', times.sunrise, Icons.wb_sunny),
        ('Dhuhr', times.dhuhr, Icons.wb_sunny),
        ('Asr', times.asr, Icons.wb_cloudy),
        ('Maghrib', times.maghrib, Icons.brightness_3),
        ('Isha', times.isha, Icons.dark_mode),
      ];

  /// The first row still ahead of now, and how many minutes until it.
  /// null after Isha (everything has passed for today).
  (String, int)? _next(PrayerTimes times) {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;
    for (final (name, time, _) in _rows(times)) {
      if (time == '—') continue;
      final h = int.parse(time.split(':')[0]);
      final m = int.parse(time.split(':')[1]);
      final minutes = h * 60 + m;
      if (minutes > nowMinutes) return (name, minutes - nowMinutes);
    }
    return null;
  }

  ListTile _tile(String name, String time, IconData icon) => ListTile(
        leading: Icon(icon),
        title: Text(name),
        trailing: Text(time,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.bold)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Prayer times · KL'),
            // Same _future as the body, so no second request.
            FutureBuilder<PrayerTimes>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done ||
                    !snapshot.hasData) {
                  return const SizedBox();
                }
                final next = _next(snapshot.data!);
                if (next == null) return const SizedBox();
                final (name, minutes) = next;
                return Text('$name in ${minutes ~/ 60}h ${minutes % 60}m',
                    style: Theme.of(context).textTheme.bodySmall);
              },
            ),
          ],
        ),
        actions: [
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
          final rows = _rows(times);
          final nextName = _next(times)?.$1;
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
                      name == nextName
                          ? Card(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              child: _tile(name, time, icon),
                            )
                          : _tile(name, time, icon),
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
