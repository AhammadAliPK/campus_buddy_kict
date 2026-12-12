// Muhammad Naqib bin Rosli · 2310795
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
    _future = _service.fetchKlTimes(); // in a FIELD, not inside build
  }

  void _reload() => setState(() {
        _future = _service.fetchKlTimes();
      });

  // "HH:MM" -> minutes since midnight (null if it can't be read)
  int? _toMinutes(String time) {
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
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _reload,
          ),
        ],
      ),
      body: FutureBuilder<PrayerTimes>(
        future: _future,
        builder: (context, snapshot) {
          // 1. still waiting
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          // 2. failed
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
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
              ),
            );
          }

          // 3. success
          final times = snapshot.data!;
          final rows = [
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          // Week 8 D: find the next prayer (Sunrise is not a prayer)
          final now = DateTime.now();
          final nowMin = now.hour * 60 + now.minute;
          int? nextIndex;
          int? minutesLeft;
          for (var i = 0; i < rows.length; i++) {
            if (rows[i].$1 == 'Sunrise') continue;
            final mins = _toMinutes(rows[i].$2);
            if (mins != null && mins > nowMin) {
              nextIndex = i;
              minutesLeft = mins - nowMin;
              break;
            }
          }

          final String countdown;
          if (nextIndex == null || minutesLeft == null) {
            countdown = 'All done today, Fajr is next tomorrow';
          } else {
            final h = minutesLeft ~/ 60;
            final m = minutesLeft % 60;
            final name = rows[nextIndex].$1;
            countdown = h > 0 ? '$name in ${h}h ${m}m' : '$name in ${m}m';
          }

          final scheme = Theme.of(context).colorScheme;

          // Week 9 A: pull down to refresh. Header is INSIDE the ListView
          return RefreshIndicator(
            onRefresh: () async {
              _reload(); // fetch again — same as the refresh button
              await _future; // spinner stays until data/error is back
            },
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: Text('${times.gregorianDate} · Malaysia method',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                Text(countdown,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: scheme.primary, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                for (var i = 0; i < rows.length; i++)
                  Card(
                    color: i == nextIndex
                        ? scheme.primaryContainer
                        : Colors.transparent,
                    elevation: i == nextIndex ? 2 : 0,
                    child: ListTile(
                      leading: Icon(rows[i].$3),
                      title: Text(rows[i].$1),
                      subtitle: i == nextIndex ? const Text('Next') : null,
                      trailing: Text(rows[i].$2,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold)),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}