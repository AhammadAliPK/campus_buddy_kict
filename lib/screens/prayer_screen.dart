import 'package:flutter/material.dart';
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

  @override
  void initState() {
    super.initState();
    _future = _service.fetchKlTimes(); // in a FIELD — never inside build
  }

  void _reload() => setState(() {
        _future = _service.fetchKlTimes();
      });

  // ---------- helpers (Step 7 & 8) ----------

  List<PrayerRow> _rowsFor(PrayerTimes t) => [
        ('Fajr', t.fajr, Icons.nightlight),
        ('Sunrise', t.sunrise, Icons.wb_sunny),
        ('Dhuhr', t.dhuhr, Icons.wb_sunny),
        ('Asr', t.asr, Icons.wb_cloudy),
        ('Maghrib', t.maghrib, Icons.brightness_3),
        ('Isha', t.isha, Icons.dark_mode),
      ];

  /// 'HH:MM' -> minutes since midnight. null if it isn't a time (e.g. '—').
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

  /// First row still ahead of now. After Isha -> 0 (tomorrow's Fajr).
  int _nextIndex(List<PrayerRow> rows) {
    final now = _nowMinutes();
    for (var i = 0; i < rows.length; i++) {
      final m = _toMinutes(rows[i].$2);
      if (m != null && m > now) return i;
    }
    return 0;
  }

  /// "Asr in 2h 15m"
  String _countdownText(PrayerTimes t) {
    final rows = _rowsFor(t);
    final next = _nextIndex(rows);
    final target = _toMinutes(rows[next].$2);
    if (target == null) return '';
    var diff = target - _nowMinutes();
    if (diff <= 0) diff += 24 * 60; // tomorrow's Fajr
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
        // ===== BUG 1 experiment =====
        future: _future, // CORRECT: the request was made once, in initState
        // future: _service.fetchKlTimes(), // BUG: new request on EVERY rebuild
        // To try the bug: put // in front of the CORRECT line,
        // and remove the // from the BUG line.
        // ============================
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
          // 3. success
          final times = snapshot.data!;
          final rows = _rowsFor(times);
          final next = _nextIndex(rows);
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
                    for (var i = 0; i < rows.length; i++)
                      _prayerTile(context, rows[i], isNext: i == next),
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