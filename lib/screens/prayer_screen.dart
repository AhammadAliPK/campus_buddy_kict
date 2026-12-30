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

  @override
  void initState() {
    super.initState();
    _future = _service.fetchKlTimes(); // in a FIELD — see tip below
  }

  void _reload() {
    setState(() {
      _future = _service.fetchKlTimes();
    });
    final player = AudioPlayer();
    player.play(AssetSource('sounds/bell.mp3'));
  }

  Widget _row(BuildContext context, String name, String time, IconData icon) =>
      ListTile(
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

          // Step 7: the first row still ahead of "now" is the next prayer
          final now = DateTime.now();
          final nowMinutes = now.hour * 60 + now.minute;
          int? nextIndex;
          int minutesLeft = 0;
          for (var i = 0; i < rows.length; i++) {
            final parts = rows[i].$2.split(':');
            final h = int.tryParse(parts[0]);
            final m = parts.length > 1 ? int.tryParse(parts[1]) : null;
            if (h == null || m == null) continue; // '—' = time missing
            final rowMinutes = h * 60 + m;
            if (rowMinutes > nowMinutes) {
              nextIndex = i;
              minutesLeft = rowMinutes - nowMinutes;
              break;
            }
          }

          return RefreshIndicator(
            onRefresh: () async {
              _reload(); // fetch again — same as the ⟳ button
              await _future; // spinner stays until data/error is back
            },
            child: ListView(
              children: [
                // Week 8 Step 8: "Asr in 2h 15m"
                if (nextIndex != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                        '${rows[nextIndex].$1} in '
                        '${minutesLeft ~/ 60}h ${minutesLeft % 60}m',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: Theme.of(context).colorScheme.primary)),
                  ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${times.gregorianDate} · Malaysia method',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                // Week 8 Step 7: the next prayer gets a coloured Card
                for (final (i, (name, time, icon)) in rows.indexed)
                  if (i == nextIndex)
                    Card(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: _row(context, name, time, icon),
                    )
                  else
                    _row(context, name, time, icon),
              ],
            ),
          );
        },
      ),
    );
  }
}
