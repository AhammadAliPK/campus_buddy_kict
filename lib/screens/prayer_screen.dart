import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

/// Shared with the Home card so its subtitle shows the chosen city.
const kPrayerCityPref = 'prayer_city';

/// Week 10 homework 1: daily Fajr reminder (saved on/off + notification id).
const _kFajrReminderPref = 'fajr_reminder';
const _kFajrNotificationId = 1001; // fixed id: course ids are code hashes

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];

  final _service = PrayerService();
  String _city = _cities.first;
  late Future<PrayerTimes> _future;

  // Homework 1: prayers the user pinned to the top "for today" (newest first).
  // Screen state only, so it resets when the screen is closed.
  final List<String> _pinned = [];

  bool _fajrReminderOn = false;

  @override
  void initState() {
    super.initState();
    _future = _loadSavedCityThenFetch(); // in a FIELD, never inside build()
  }

  /// Homework 3: restore the last chosen city, then fetch its times.
  Future<PrayerTimes> _loadSavedCityThenFetch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(kPrayerCityPref);
      if (saved != null && _cities.contains(saved) && mounted) {
        setState(() => _city = saved); // so title + dropdown show it too
      }
      final fajrOn = prefs.getBool(_kFajrReminderPref) ?? false;
      if (mounted) setState(() => _fajrReminderOn = fajrOn);
    } catch (_) {
      // Storage unavailable: fall back to the default city.
    }
    return _fetch(_city);
  }

  // Week 10: one player kept in the State, chimes only when data just arrived
  // (never in build(), which would replay on every rebuild).
  final _player = AudioPlayer();

  Future<PrayerTimes> _fetch(String city) async {
    final times = await _service.fetchTimes(city);
    if (mounted) _player.play(AssetSource('sounds/bell.mp3'));
    // Fajr drifts a minute or two over the weeks, and the city may have
    // changed: keep the daily reminder in step with the freshest times.
    if (_fajrReminderOn) _scheduleFajr(times);
    return times;
  }

  /// '{name} at {time}' every day — matchDateTimeComponents.time repeats it.
  Future<bool> _scheduleFajr(PrayerTimes times) async {
    final minutes = _minutes(times.fajr);
    if (minutes == null) return false;
    await ReminderService.scheduleDaily(
      _kFajrNotificationId,
      'Fajr at ${times.fajr}',
      'Prayer time in $_city',
      minutes ~/ 60,
      minutes % 60,
    );
    return true;
  }

  /// AppBar toggle for the daily Fajr reminder.
  Future<void> _toggleFajrReminder() async {
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

    if (_fajrReminderOn) {
      await ReminderService.cancel(_kFajrNotificationId);
      say('Daily Fajr reminder off');
    } else {
      // Homework 2: denied -> explain how to switch it on, never silently.
      if (!await ReminderService.ensureAllowed(context)) return;
      final PrayerTimes times;
      try {
        times = await _future;
      } catch (_) {
        say('Load the prayer times first, then try again');
        return;
      }
      if (!await _scheduleFajr(times)) {
        say('No Fajr time to schedule');
        return;
      }
      say('Daily Fajr reminder on — every day at ${times.fajr}');
    }
    if (!mounted) return;
    setState(() => _fajrReminderOn = !_fajrReminderOn);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kFajrReminderPref, _fajrReminderOn);
    } catch (_) {}
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _reload() => setState(() {
        _future = _fetch(_city);
      });

  Future<void> _selectCity(String? city) async {
    if (city == null || city == _city) return;
    setState(() {
      _city = city;
      _future = _fetch(city);
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kPrayerCityPref, city);
    } catch (_) {}
  }

  /// 'HH:MM' -> minutes since midnight, or null if not parseable (e.g. '—').
  int? _minutes(String time) {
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
        title: Text('Prayer times · $_city'),
        actions: [
          IconButton(
            tooltip: _fajrReminderOn
                ? 'Turn off daily Fajr reminder'
                : 'Remind me at Fajr every day',
            icon: Icon(_fajrReminderOn
                ? Icons.alarm_on
                : Icons.alarm_add_outlined),
            onPressed: _toggleFajrReminder,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: DropdownButton<String>(
              isExpanded: true,
              value: _city,
              items: [
                for (final c in _cities)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: _selectCity,
            ),
          ),
          Expanded(
            child: FutureBuilder<PrayerTimes>(
              future: _future,
              builder: _buildResult,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult(
      BuildContext context, AsyncSnapshot<PrayerTimes> snapshot) {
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

    // First row still ahead of "now" is the next prayer.
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    int nextIndex = -1;
    for (var i = 0; i < rows.length; i++) {
      final m = _minutes(rows[i].$2);
      if (m != null && m > nowMin) {
        nextIndex = i;
        break;
      }
    }

    // Highlight follows the prayer by NAME, because pinning reorders the rows.
    final nextName = nextIndex >= 0 ? rows[nextIndex].$1 : null;
    // Pinned rows first (most recently pinned on top), the rest in time order.
    final ordered = [
      for (final name in _pinned)
        for (final r in rows)
          if (r.$1 == name) r,
      for (final r in rows)
        if (!_pinned.contains(r.$1)) r,
    ];

    String? countdown;
    if (nextIndex >= 0) {
      final diff = _minutes(rows[nextIndex].$2)! - nowMin;
      countdown = '${rows[nextIndex].$1} in ${diff ~/ 60}h ${diff % 60}m';
    }

    final scheme = Theme.of(context).colorScheme;
    // Week 9: pull down to reload. RefreshIndicator must wrap the scrollable
    // itself, so the header lives inside the ListView (not above it).
    return RefreshIndicator(
      onRefresh: _pullRefresh,
      child: ListView(
        // Always scrollable, so the pull works even if the list fits on screen.
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text('${times.gregorianDate} · Malaysia method',
                    style: Theme.of(context).textTheme.titleMedium),
                if (countdown != null)
                  Text(countdown,
                      style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
          for (final (name, time, icon) in ordered)
            // Homework 1: swipe a row RIGHT to pin it (or unpin it again).
            // confirmDismiss returns false, so the row snaps back instead of
            // being removed; the reorder comes from the state change.
            Dismissible(
              key: ValueKey(name),
              direction: DismissDirection.startToEnd,
              background: Container(
                color: Colors.teal.shade400,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 24),
                child: Icon(
                    _pinned.contains(name)
                        ? Icons.push_pin_outlined
                        : Icons.push_pin,
                    color: Colors.white),
              ),
              confirmDismiss: (_) async {
                setState(() {
                  if (_pinned.contains(name)) {
                    _pinned.remove(name);
                  } else {
                    _pinned.insert(0, name);
                  }
                });
                return false;
              },
              child: Card(
                color: name == nextName ? scheme.primaryContainer : null,
                child: ListTile(
                  leading: Icon(icon),
                  title: Row(
                    children: [
                      Text(name),
                      if (_pinned.contains(name)) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.push_pin, size: 16),
                      ],
                    ],
                  ),
                  trailing: Text(time,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The spinner shows until this Future completes. A failure is swallowed
  /// here on purpose: the FutureBuilder above already draws the error screen.
  Future<void> _pullRefresh() async {
    final next = _fetch(_city);
    setState(() => _future = next);
    try {
      await next;
    } catch (_) {}
  }
}
