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

  @override // in a FIELD -- see tip below
  void initState() {
    super.initState();
    _future = _service.fetchKlTimes();
  }

  void _reload() => setState(() {
        _future = _service.fetchKlTimes();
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
            const Text('Prayer times · KL'),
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
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Isha', times.isha, Icons.dark_mode),
          ];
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
                      name == next?.$1
                          ? Card(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              child: tile(name, time, icon),
                            )
                          : tile(name, time, icon),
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
