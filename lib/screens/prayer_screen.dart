import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

/// One row on screen: (name, 'HH:MM', icon)
typedef PrayerRow = (String, String, IconData);

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  late Future<PrayerTimes> _future;
  final _player = AudioPlayer(); // Week 10 — lives in the State, not build()

  @override
  void initState() {
    super.initState();
    _future = _service.fetchKlTimes(); // in a FIELD — never inside build
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _reload() => setState(() {
        // Week 10 — chime once, only when fresh data has just arrived
        _future = _service.fetchKlTimes().then((times) {
          if (mounted) _player.play(AssetSource('sounds/bell.wav'));
          return times;
        });
      });

  // ---------- helpers ----------

  List<PrayerRow> _rowsFor(PrayerTimes t) => [
        ('Fajr', t.fajr, Icons.nightlight),
        ('Sunrise', t.sunrise, Icons.wb_sunny),
        ('Dhuhr', t.dhuhr, Icons.wb_sunny),
        ('Asr', t.asr, Icons.wb_cloudy),
        ('Maghrib', t.maghrib, Icons.brightness_3),
        ('Isha', t.isha, Icons.dark_mode),
      ];

  int? _toMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  int _nowMinutes() {
    final now = DateTime.now();
    return now.hour * 60 + now.minute;
  }

  int _nextIndex(List<PrayerRow> rows) {
    final now = _nowMinutes();
    for (var i = 0; i < rows.length; i++) {
      final m = _toMinutes(rows[i].$2);
      if (m != null && m > now) return i;
    }
    return 0; // after Isha -> tomorrow's Fajr
  }

  String _countdownText(PrayerTimes t) {
    final rows = _rowsFor(t);
    final next = _nextIndex(rows);
    final target = _toMinutes(rows[next].$2);
    if (target == null) return '';
    var diff = target - _nowMinutes();
    if (diff <= 0) diff += 24 * 60;
    return '${rows[next].$1} in ${diff ~/ 60}h ${diff % 60}m';
  }

  Widget _prayerTile(BuildContext context, PrayerRow row,
      {required bool isNext}) {
    final (name, time, icon) = row;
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
    if (!isNext) return tile;
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: tile,
    );
  }

  // ---------- the screen ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<PrayerTimes>(
          future: _future,
          builder: (context, snapshot) {
            final sub =
                snapshot.hasData ? _countdownText(snapshot.data!) : '';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Prayer times · KL'),
                if (sub.isNotEmpty)
                  Text(sub, style: Theme.of(context).textTheme.bodySmall),
              ],
            );
          },
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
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
          // 3. success — Week 9: pull down to refresh
          final times = snapshot.data!;
          final rows = _rowsFor(times);
          final next = _nextIndex(rows);
          return RefreshIndicator(
            onRefresh: () async {
              _reload(); // fetch again — same as the ⟳ button
              try {
                await _future; // spinner stays until data/error is back
              } catch (e) {
                debugPrint('Refresh failed: $e'); // error screen shows it
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                // header is now INSIDE the ListView (no Column / Expanded)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('${times.gregorianDate} · Malaysia method',
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                for (var i = 0; i < rows.length; i++)
                  _prayerTile(context, rows[i], isNext: i == next),
              ],
            ),
          );
        },
      ),
    );
  }
}