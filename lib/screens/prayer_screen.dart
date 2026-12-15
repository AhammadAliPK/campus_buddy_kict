import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:audioplayers/audioplayers.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  final _player = AudioPlayer();
  late Future<PrayerTimes> _future;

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
    _future.then(
      (_) {
        if (mounted) {
          _player.play(AssetSource('sounds/bell.mp3'));
        }
      },
      onError: (_) {},
    );
  }

  // Part D Steps 7 & 8: Find the next prayer index and rough countdown text
  (int index, String countdown)? _findNextPrayer(
    List<(String, String, IconData)> rows,
  ) {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;

    for (int i = 0; i < rows.length; i++) {
      final parts = rows[i].$2.split(':');
      if (parts.length < 2) continue;

      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h == null || m == null) continue;

      final prayerMinutes = h * 60 + m;
      if (prayerMinutes > nowMinutes) {
        final diff = prayerMinutes - nowMinutes;
        final hours = diff ~/ 60;
        final mins = diff % 60;
        final text = hours > 0
            ? '${rows[i].$1} in ${hours}h ${mins}m'
            : '${rows[i].$1} in ${mins}m';
        return (i, text);
      }
    }
    return null;
  }

  Widget _buildPrayerRow(
    BuildContext context,
    String name,
    String time,
    IconData icon,
    bool isNext,
  ) {
    final tile = ListTile(
      leading: Icon(icon),
      title: Text(name),
      trailing: Text(
        time,
        style: Theme.of(context)
            .textTheme
            .titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );

    if (isNext) {
      return Card(
        color: Theme.of(context).colorScheme.primaryContainer,
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: tile,
      );
    }
    return tile;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times — KL'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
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
              child: Padding(
                padding: const EdgeInsets.all(24),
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

          final next = _findNextPrayer(rows);

          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: Text(
                    '${times.gregorianDate} · Malaysia method',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    next?.$2 ?? 'All prayers completed for today',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                for (int i = 0; i < rows.length; i++)
                  _buildPrayerRow(
                    context,
                    rows[i].$1,
                    rows[i].$2,
                    rows[i].$3,
                    next?.$1 == i,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}