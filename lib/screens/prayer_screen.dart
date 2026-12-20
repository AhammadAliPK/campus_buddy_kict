import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  late Future<PrayerTimes> _future;

  // Assignment 8 (1): daily Fajr reminder
  static const _fajrId = 1001;
  bool _fajrOn = false;

  Future<void> _toggleFajr() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_fajrOn) {
      await ReminderService.cancel(_fajrId);
      setState(() => _fajrOn = false);
      messenger.showSnackBar(
          const SnackBar(content: Text('Daily Fajr reminder off')));
      return;
    }
    if (!await ReminderService.isAllowed()) {
      messenger.showSnackBar(SnackBar(
        content: Text(ReminderService.howToEnable),
        duration: const Duration(seconds: 6),
      ));
      return;
    }
    final PrayerTimes times;
    try {
      times = await _future;
    } catch (_) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Load the prayer times first, then try again')));
      return;
    }
    final parts = times.fajr.split(':'); // '05:50'
    final h = int.tryParse(parts[0]);
    final m = parts.length > 1 ? int.tryParse(parts[1]) : null;
    if (h == null || m == null) return;
    await ReminderService.scheduleDaily(
        _fajrId, 'Fajr at ${times.fajr}', 'Time for Fajr prayer', h, m);
    if (!mounted) return;
    setState(() => _fajrOn = true);
    messenger.showSnackBar(SnackBar(
        content: Text('Fajr reminder set for ${times.fajr} every day')));
  }

  @override
  void initState() {
    super.initState();
    _future = _service.fetchKlTimes(); // in a FIELD, not inside build
  }

  final _player = AudioPlayer(); // kept in the State, not in build()

  void _reload() => setState(() {
        _future = _service.fetchKlTimes().then((times) {
          _player.play(AssetSource('sounds/bell.mp3')); // fresh data arrived
          return times;
        });
      });

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  // Step 7: 'HH:MM' -> minutes since midnight. Returns null for '—'.
  int? _minutesOf(String time) {
    final parts = time.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  // Step 7: index of the first row still ahead of now, or -1 after Isha.
  int _nextIndex(List<(String, String, IconData)> rows) {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;
    for (int i = 0; i < rows.length; i++) {
      final mins = _minutesOf(rows[i].$2);
      if (mins != null && mins > nowMinutes) return i;
    }
    return -1;
  }

  // Step 8: "Asr in 2h 15m"
  String _countdown(List<(String, String, IconData)> rows, int next) {
    if (next == -1) return 'All prayers done for today';
    final now = DateTime.now();
    final diff = _minutesOf(rows[next].$2)! - (now.hour * 60 + now.minute);
    final h = diff ~/ 60;
    final m = diff % 60;
    return '${rows[next].$1} in ${h > 0 ? '${h}h ' : ''}${m}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times · KL'),
        actions: [
          IconButton(
            icon: Icon(_fajrOn ? Icons.alarm_on : Icons.alarm_add),
            tooltip: 'Daily Fajr reminder',
            onPressed: _toggleFajr,
          ),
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
          final next = _nextIndex(rows);
          final scheme = Theme.of(context).colorScheme;

          return RefreshIndicator(
            onRefresh: () async {
              _reload(); // fetch again, same as the ↻ button
              await _future; // spinner stays until data/error is back
            },
            child: ListView(
              // lets you pull even when all 6 rows fit on screen
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                  child: Text('${times.gregorianDate} · Malaysia method',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                Text(_countdown(rows, next),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.primary)),
                const SizedBox(height: 8),
                for (int i = 0; i < rows.length; i++)
                  Card(
                    color: i == next ? scheme.primaryContainer : null,
                    elevation: i == next ? 2 : 0,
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
