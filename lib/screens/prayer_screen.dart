import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  final _chime = AudioPlayer();
  PrayerTimes? _latest;
  bool _fajrReminderOn = false;
  static const _fajrId = 1001; // stable id for the daily Fajr reminder
  String _city = 'Kuala Lumpur';
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];
  static const _cityKey = 'prayer_city';

  @override
  void initState() {
    super.initState();
    _fetch(); // in a FIELD — see tip below
    _loadCity();
  }

  @override
  void dispose() {
    _chime.dispose();
    super.dispose();
  }

  /// Fetch times for [_city]; on fresh data play one clean chime (not in
  /// build(), so rebuilds never replay it). Errors skip the chime and reach
  /// the FutureBuilder's error UI.
  void _fetch() {
    _future = _service.fetchTimes(city: _city).then((times) {
      _latest = times;
      _chime.play(AssetSource('sounds/bell.mp3'));
      return times;
    });
  }

  void _reload() => setState(_fetch);

  /// Load the persisted city (if any), then refetch for it.
  Future<void> _loadCity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_cityKey);
      if (saved != null && _cities.contains(saved) && mounted) {
        setState(() {
          _city = saved;
          _fetch();
        });
      }
    } catch (_) {
      // Ignore: shared_preferences may be unavailable in widget tests.
    }
  }

  Future<void> _onCityChanged(String? city) async {
    if (city == null || city == _city) return;
    setState(() {
      _city = city;
      _fetch();
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cityKey, city);
    } catch (_) {
      // Ignore persistence failures (e.g. plugin missing in tests).
    }
  }

  /// Homework 1: daily Fajr reminder, repeating every day at Fajr time.
  Future<void> _toggleFajrReminder() async {
    if (_fajrReminderOn) {
      await ReminderService.cancel(_fajrId);
      if (mounted) setState(() => _fajrReminderOn = false);
      return;
    }
    final times = _latest;
    if (times == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Wait for prayer times to load first.')),
        );
      }
      return;
    }
    final parts = times.fajr.split(':');
    final h = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    final m = parts.length > 1 ? int.tryParse(parts[1]) : null;
    if (h == null || m == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fajr time is unavailable.')),
        );
      }
      return;
    }
    final allowed = await ReminderService.areNotificationsEnabled();
    if (!allowed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are off. Switch on: '
            'Settings > Apps > Campus Buddy KICT > Notifications '
            '(iPhone: Settings > Notifications > Campus Buddy KICT).',
          ),
          duration: Duration(seconds: 5),
        ),
      );
      return;
    }
    final now = DateTime.now();
    final when = DateTime(now.year, now.month, now.day, h, m);
    await ReminderService.schedule(
      _fajrId,
      'Fajr',
      'Fajr at ${times.fajr}',
      when,
      matchComponents: DateTimeComponents.time,
    );
    if (mounted) {
      setState(() => _fajrReminderOn = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Daily Fajr reminder on (${times.fajr}).')),
      );
    }
  }

  /// "HH:MM" -> minutes since midnight, null if missing/unparseable.
  int? _toMinutes(String time) {
    if (time == '—' || !time.contains(':')) return null;
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Prayer times · $_city'),
        actions: [
          IconButton(
            icon: Icon(_fajrReminderOn
                ? Icons.notifications_active
                : Icons.notifications_none),
            tooltip: _fajrReminderOn
                ? 'Cancel daily Fajr reminder'
                : 'Remind daily at Fajr',
            onPressed: _toggleFajrReminder,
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
            ('Imsak', times.imsak, Icons.bedtime),
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Sunset', times.sunset, Icons.wb_twilight),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          // --- Step 7: highlight the next prayer ---
          final now = DateTime.now();
          final nowMinutes = now.hour * 60 + now.minute;
          int nextIndex = -1;
          for (var i = 0; i < rows.length; i++) {
            final mins = _toMinutes(rows[i].$2);
            if (mins != null && mins > nowMinutes) {
              nextIndex = i;
              break;
            }
          }
          // After Isha: wrap to Fajr tomorrow.
          final wrapped = nextIndex == -1;
          if (wrapped) nextIndex = 0;

          // --- Step 8 (bonus): "Asr in 2h 15m" ---
          String countdown = '';
          final nextMinutes = _toMinutes(rows[nextIndex].$2);
          if (nextMinutes != null) {
            var diff = (nextMinutes - nowMinutes + 24 * 60) % (24 * 60);
            final h = diff ~/ 60;
            final m = diff % 60;
            final name = rows[nextIndex].$1;
            countdown = wrapped
                ? '$name tomorrow in ${h}h ${m}m'
                : '$name in ${h}h ${m}m';
          }

          return RefreshIndicator(
            onRefresh: () async {
              _reload(); // fetch again — same as the refresh button
              await _future; // spinner stays until data/error is back
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: Row(
                    children: [
                      const Text('City: '),
                      DropdownButton<String>(
                        value: _city,
                        items: [
                          for (final c in _cities)
                            DropdownMenuItem(value: c, child: Text(c)),
                        ],
                        onChanged: _onCityChanged,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: Text('${times.gregorianDate} · Malaysia method',
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                if (countdown.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(countdown,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(
                                color: Theme.of(context).colorScheme.primary)),
                  ),
                for (var i = 0; i < rows.length; i++)
                  if (i == nextIndex)
                    Card(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      child: ListTile(
                        leading: Icon(rows[i].$3),
                        title: Text(rows[i].$1,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        trailing: Text(rows[i].$2,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold)),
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
