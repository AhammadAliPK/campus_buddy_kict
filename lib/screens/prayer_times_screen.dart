import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  final _service = PrayerService();
  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchKlTimes();
  }

  void _reload() => setState(() {
        _future = _service.fetchKlTimes();
        final player = AudioPlayer();
        player.play(AssetSource('sounds/bell.mp3'));
      });

  int _nextPrayerIndex(List<(String, String, IconData)> rows) {
    final now = DateTime.now();
    for (int i = 0; i < rows.length; i++) {
      final parts = rows[i].$2.split(':');
      if (parts.length != 2) continue;
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h == null || m == null) continue;
      if (h > now.hour || (h == now.hour && m > now.minute)) return i;
    }
    return -1;
  }

  String _countdownText(List<(String, String, IconData)> rows, int index) {
    if (index < 0) return '';
    final parts = rows[index].$2.split(':');
    if (parts.length != 2) return '';
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return '';
    final now = DateTime.now();
    var diffMin = (h * 60 + m) - (now.hour * 60 + now.minute);
    if (diffMin <= 0) return '';
    final hours = diffMin ~/ 60;
    final mins = diffMin % 60;
    if (hours > 0) return '${rows[index].$1} in ${hours}h ${mins}m';
    return '${rows[index].$1} in ${mins}m';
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

          final nextIdx = _nextPrayerIndex(rows);
          final countdown = _countdownText(rows, nextIdx);

          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text('${times.gregorianDate} · Malaysia method',
                          style: Theme.of(context).textTheme.titleMedium),
                      if (countdown.isNotEmpty)
                        Text(countdown,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary)),
                    ],
                  ),
                ),
                for (int i = 0; i < rows.length; i++)
                  if (i == nextIdx)
                    Card(
                      color: Theme.of(context)
                          .colorScheme
                          .primaryContainer,
                      margin: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      child: ListTile(
                        leading: Icon(rows[i].$3),
                        title: Text(rows[i].$1),
                        trailing: Text(rows[i].$2,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                    fontWeight: FontWeight.bold)),
                      ),
                    )
                  else
                    ListTile(
                      leading: Icon(rows[i].$3),
                      title: Text(rows[i].$1),
                      trailing: Text(rows[i].$2,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold)),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
