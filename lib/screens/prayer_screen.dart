import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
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
  final _player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _future = _service.fetchKlTimes();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = _service.fetchKlTimes();
    });
    // chime only once fresh data has arrived
    _future.then(
      (_) => _player.play(AssetSource('sounds/bell.mp3')),
      onError: (_) {},
    );
  }

  String? _nextPrayerSummary(PrayerTimes times) {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;
    final entries = [
      ('Fajr', times.fajr),
      ('Sunrise', times.sunrise),
      ('Dhuhr', times.dhuhr),
      ('Asr', times.asr),
      ('Maghrib', times.maghrib),
      ('Isha', times.isha),
    ];

    for (final (name, time) in entries) {
      final parts = time.split(':');
      if (parts.length < 2) continue;
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h == null || m == null) continue;

      final targetMinutes = h * 60 + m;
      if (targetMinutes > nowMinutes) {
        final diff = targetMinutes - nowMinutes;
        final diffH = diff ~/ 60;
        final diffM = diff % 60;
        return diffH > 0
            ? '$name in ${diffH}h ${diffM}m'
            : '$name in ${diffM}m';
      }
    }
    return 'All prayers for today completed';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PrayerTimes>(
      future: _future,
      builder: (context, snapshot) {
        final subtitle = snapshot.hasData
            ? _nextPrayerSummary(snapshot.data!)
            : null;

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Prayer times KL'),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
            actions: [
              IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
            ],
          ),
          body: Builder(
            builder: (context) {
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

              final times = snapshot.data!;
              final rows = [
                ('Fajr', times.fajr, Icons.nightlight),
                ('Sunrise', times.sunrise, Icons.wb_sunny),
                ('Dhuhr', times.dhuhr, Icons.wb_sunny),
                ('Asr', times.asr, Icons.wb_cloudy),
                ('Maghrib', times.maghrib, Icons.brightness_3),
                ('Isha', times.isha, Icons.dark_mode),
              ];

              final now = DateTime.now();
              final nowMinutes = now.hour * 60 + now.minute;
              int nextIndex = -1;
              for (int i = 0; i < rows.length; i++) {
                final parts = rows[i].$2.split(':');
                if (parts.length >= 2) {
                  final h = int.tryParse(parts[0]) ?? 0;
                  final m = int.tryParse(parts[1]) ?? 0;
                  if (h * 60 + m > nowMinutes) {
                    nextIndex = i;
                    break;
                  }
                }
              }

              return RefreshIndicator(
                onRefresh: () async {
                  _reload();
                  try {
                    await _future;
                  } catch (_) {
                    // FutureBuilder shows the error
                  }
                },
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        '${times.gregorianDate} · Malaysia method',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    for (int i = 0; i < rows.length; i++)
                      Card(
                        color: i == nextIndex
                            ? Theme.of(context).colorScheme.primaryContainer
                            : null,
                        child: ListTile(
                          leading: Icon(rows[i].$3),
                          title: Text(rows[i].$1),
                          trailing: Text(
                            rows[i].$2,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}