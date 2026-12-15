import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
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
  final _player = AudioPlayer();
  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  PrayerTimes? _times;

  Future<PrayerTimes> _load() async {
    final times = await _service.fetchKlTimes();
    _times = times;
    _player.play(AssetSource('sounds/bell.wav')).catchError((_) {});
    return times;
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _toggleFajr() async {
    if (ReminderService.fajrOn) {
      await ReminderService.cancel(ReminderService.fajrId);
      setState(() => ReminderService.fajrOn = false);
      _say('Daily Fajr reminder off');
      return;
    }
    final fajr = _times?.fajr;
    final minutes = fajr == null ? null : _minutesOfDay(fajr);
    if (fajr == null || minutes == null) {
      _say('Load prayer times first');
      return;
    }
    if (!await ReminderService.notificationsEnabled()) {
      if (mounted) _say(ReminderService.permissionHelp);
      return;
    }
    await ReminderService.scheduleDaily(
      ReminderService.fajrId,
      'Fajr',
      'Fajr at $fajr',
      minutes ~/ 60,
      minutes % 60,
    );
    if (!mounted) return;
    setState(() => ReminderService.fajrOn = true);
    _say('Fajr reminder set for $fajr every day');
  }

  void _reload() => setState(() {
    _future = _load();
  });

  int? _minutesOfDay(String time) {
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
            tooltip: 'Daily Fajr reminder',
            icon: Icon(
              ReminderService.fajrOn
                  ? Icons.alarm_on
                  : Icons.alarm_add_outlined,
            ),
            onPressed: _toggleFajr,
          ),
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
          final nowMin = now.hour * 60 + now.minute;
          String? nextName;
          int? minutesLeft;
          for (final (name, time, _) in rows) {
            final m = _minutesOfDay(time);
            if (m != null && m > nowMin) {
              nextName = name;
              minutesLeft = m - nowMin;
              break;
            }
          }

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
                      Text(
                        '${times.gregorianDate} · Malaysia method',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (nextName != null && minutesLeft != null)
                        Text(
                          '$nextName in ${minutesLeft ~/ 60}h ${minutesLeft % 60}m',
                        ),
                    ],
                  ),
                ),
                for (final (name, time, icon) in rows)
                  Card(
                    color: name == nextName
                        ? Theme.of(context).colorScheme.primaryContainer
                        : null,
                    elevation: name == nextName ? 1 : 0,
                    child: ListTile(
                      leading: Icon(icon),
                      title: Text(name),
                      trailing: Text(
                        time,
                        style: Theme.of(context).textTheme.titleLarge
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
  }
}
