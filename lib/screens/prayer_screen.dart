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
    _future = _service.fetchKlTimes(); // in a FIELD, never inside build()
  }

  void _reload() => setState(() {
        _future = _service.fetchKlTimes();
      });

  /// 'HH:MM' -> minutes since midnight, or null if not parseable (e.g. '—').
  int? _minutes(String time) {
    final parts = time.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times · KL'),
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

          // Step 7: first row still ahead of "now" is the next prayer.
          final now = DateTime.now();
          final nowMin = now.hour * 60 + now.minute;
          int nextIndex = -1;
          for (var i = 0; i < rows.length; i++) {
            final m = _minutes(rows[i].$2);
            if (m != null && m > nowMin) {
              nextIndex = i;
              break;
            }
          }

          // Step 8: "Asr in 2h 15m"
          String? countdown;
          if (nextIndex >= 0) {
            final diff = _minutes(rows[nextIndex].$2)! - nowMin;
            countdown = '${rows[nextIndex].$1} in ${diff ~/ 60}h ${diff % 60}m';
          }

          final scheme = Theme.of(context).colorScheme;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Text('${times.gregorianDate} · Malaysia method',
                        style: Theme.of(context).textTheme.titleMedium),
                    if (countdown != null)
                      Text(countdown,
                          style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (var i = 0; i < rows.length; i++)
                      Card(
                        color:
                            i == nextIndex ? scheme.primaryContainer : null,
                        child: ListTile(
                          leading: Icon(rows[i].$3),
                          title: Text(rows[i].$1),
                          trailing: Text(rows[i].$2,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                        ),
                      ),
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
