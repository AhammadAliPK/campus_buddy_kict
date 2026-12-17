import 'package:audioplayers/audioplayers.dart';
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
  final _player = AudioPlayer(); // Week 10: one player, kept in the State
  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _load(); // in a FIELD, not inside build
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  // Week 10 Step 18: fetch, and chime once when fresh data arrives
  Future<PrayerTimes> _load() async {
    final times = await _service.fetchKlTimes();
    _player.play(AssetSource('sounds/bell.mp3'));
    return times;
  }

  void _reload() => setState(() {
        _future = _load();
      });

  // Week 8 Step 7: "13:11" -> minutes since midnight (791)
  int _minutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return -1;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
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
          // 1) still waiting
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          // 2) failed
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
          // 3) success
          final times = snapshot.data!;
          final rows = [
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          // Week 8 Step 7: the first row still ahead of "now" is the next prayer
          final now = DateTime.now();
          final nowMin = now.hour * 60 + now.minute;
          final nextIndex = rows.indexWhere((r) => _minutes(r.$2) > nowMin);

          // Week 8 Step 8 bonus: "Asr in 2h 15m"
          String countdown = 'Next: Fajr tomorrow';
          if (nextIndex != -1) {
            final diff = _minutes(rows[nextIndex].$2) - nowMin;
            countdown =
                '${rows[nextIndex].$1} in ${diff ~/ 60}h ${diff % 60}m';
          }

          // Week 9 Step 1: pull down to refresh
          return RefreshIndicator(
            onRefresh: () async {
              _reload(); // fetch again — same as the refresh button
              await _future; // spinner stays until data/error is back
            },
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text('${times.gregorianDate} · Malaysia method',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(countdown),
                    ],
                  ),
                ),
                for (var i = 0; i < rows.length; i++)
                  Card(
                    // only the next prayer gets the coloured card
                    color: i == nextIndex
                        ? Theme.of(context).colorScheme.primaryContainer
                        : Colors.transparent,
                    elevation: i == nextIndex ? 1 : 0,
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
          );
        },
      ),
    );
  }
}