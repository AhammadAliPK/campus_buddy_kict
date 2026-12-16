import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart'; // Week 10 Step 18
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart'; // Week 10 HW1

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  static const _cityKey = 'prayer_city'; // Homework 3: the saved key

  final _service = PrayerService();
  final _prefs = SharedPreferencesAsync(); // Homework 3
  // Week 10 Homework 1: daily Fajr reminder, on/off, remembered
  static const _fajrKey = 'fajr_reminder';
  static const _fajrId = 1001;
  bool _fajrOn = false;
  String _city = PrayerService.cities.first; // Homework 1: remembered choice
  late Future<PrayerTimes> _future;

  // Week 9 Homework 1: the pinned row, and the date it was pinned on
  // ("for today": a new date from the API = nothing pinned).
  String? _pinned;
  String? _pinnedDate;

  @override
  void initState() {
    super.initState();
    _future = _loadSavedCityThenFetch(); // still in a FIELD
    _prefs.getBool(_fajrKey).then((on) {
      if (on == true && mounted) setState(() => _fajrOn = true);
    });
  }

  /// Homework 3: read the saved city first, then fetch that city.
  /// initState cannot await, so this whole thing is the Future.
  Future<PrayerTimes> _loadSavedCityThenFetch() async {
    final saved = await _prefs.getString(_cityKey);
    if (saved != null && PrayerService.cities.contains(saved) && mounted) {
      setState(() => _city = saved);
    }
    return _service.fetchTimes(_city);
  }

  // Week 10 Step 18: ONE player, kept in the State (not made in build)
  final _player = AudioPlayer();

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = _service.fetchTimes(_city);
    });
    // Week 10 Step 18: chime once, when the fresh times have arrived
    _future.then((_) {
      if (mounted) _player.play(AssetSource('sounds/bell.mp3'));
    }, onError: (_) {}); // failed load = no chime
  }

  /// Homework 1 + 3: new choice -> remember it, save it, fetch it.
  void _pickCity(String? city) {
    if (city == null || city == _city) return;
    setState(() {
      _city = city;
      _future = _service.fetchTimes(city);
    });
    _prefs.setString(_cityKey, city);
  }

  /// Homework 1: swipe right pins a row; swiping the pinned row unpins it.
  void _togglePin(String name, String date) {
    setState(() {
      if (_pinned == name && _pinnedDate == date) {
        _pinned = null; // swipe it again -> back to its normal place
      } else {
        _pinned = name;
        _pinnedDate = date;
      }
    });
  }

  /// Week 10 Homework 1: toggle "Fajr at 05:42" every day.
  Future<void> _toggleFajr() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_fajrOn) {
      await ReminderService.cancel(_fajrId);
      if (!mounted) return;
      setState(() => _fajrOn = false);
      _prefs.setBool(_fajrKey, false);
      messenger.showSnackBar(
          const SnackBar(content: Text('Daily Fajr reminder off')));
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
    final parts = times.fajr.split(':');
    await ReminderService.scheduleDaily(
      _fajrId,
      'Fajr at ${times.fajr}', // '{name} at {time}'
      'Time for Fajr · $_city',
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
    if (!mounted) return;
    setState(() => _fajrOn = true);
    _prefs.setBool(_fajrKey, true);
    messenger.showSnackBar(SnackBar(
        content: Text('Daily Fajr reminder on · every day at ${times.fajr}')));
  }

  // ---------- Step 7 + 8 helpers ----------

  /// "05:42" -> minutes since midnight (342). null if it isn't a time ("—").
  int? _toMinutes(String time) {
    final parts = time.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  List<(String, String, IconData)> _rowsFor(PrayerTimes times) => [
    ('Imsak', times.imsak, Icons.bedtime), // Homework 2
    ('Fajr', times.fajr, Icons.nightlight),
    ('Sunrise', times.sunrise, Icons.wb_sunny),
    ('Dhuhr', times.dhuhr, Icons.wb_sunny),
    ('Asr', times.asr, Icons.wb_cloudy),
    ('Sunset', times.sunset, Icons.wb_twilight), // Homework 2
    ('Maghrib', times.maghrib, Icons.brightness_3),
    ('Isha', times.isha, Icons.dark_mode),
  ];

  /// Step 7: index of the first row still ahead of "now", or -1 after Isha.
  int _nextIndex(List<(String, String, IconData)> rows) {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;
    for (var i = 0; i < rows.length; i++) {
      final mins = _toMinutes(rows[i].$2);
      if (mins != null && mins > nowMinutes) return i;
    }
    return -1;
  }

  /// Step 8 (bonus): "Asr in 2h 15m".
  String _countdown(PrayerTimes times) {
    final rows = _rowsFor(times);
    final i = _nextIndex(rows);
    if (i == -1) return 'All done for today · Fajr tomorrow at ${times.fajr}';
    final now = DateTime.now();
    final diff = _toMinutes(rows[i].$2)! - (now.hour * 60 + now.minute);
    final h = diff ~/ 60;
    final m = diff % 60;
    return '${rows[i].$1} in ${h > 0 ? '${h}h ' : ''}${m}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Prayer times · $_city'),
            FutureBuilder<PrayerTimes>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done ||
                    !snapshot.hasData) {
                  return const SizedBox.shrink();
                }
                return Text(
                  _countdown(snapshot.data!),
                  style: Theme.of(context).textTheme.bodySmall,
                );
              },
            ),
          ],
        ),
        actions: [
          // Week 10 Homework 1: daily Fajr reminder on/off
          IconButton(
            icon: Icon(_fajrOn ? Icons.alarm_on : Icons.alarm_off),
            tooltip: 'Daily Fajr reminder',
            onPressed: _toggleFajr,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: Column(
        children: [
          // Homework 1: the city dropdown, outside the FutureBuilder so it
          // stays on screen while loading and on the error screen too.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                const Icon(Icons.location_city),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButton<String>(
                    value: _city,
                    isExpanded: true,
                    items: [
                      for (final c in PrayerService.cities)
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: _pickCity,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<PrayerTimes>(
              future: _future,
              builder: (context, snapshot) {
                // 1. still waiting -> spinner
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                // 2. failed -> icon + message + Retry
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
                // 3. success -> the list
                final times = snapshot.data!;
                final rows = _rowsFor(times);
                // Step 7: work out "next" BEFORE moving any row, because it
                // depends on the time order. Remember it by NAME.
                final next = _nextIndex(rows);
                final nextName = next == -1 ? null : rows[next].$1;
                // Homework 1: the pinned row goes to the top (today only)
                final pinned = _pinnedDate == times.gregorianDate
                    ? _pinned
                    : null;
                final p = rows.indexWhere((r) => r.$1 == pinned);
                if (p > 0) rows.insert(0, rows.removeAt(p));
                final scheme = Theme.of(context).colorScheme;
                // Week 9 Step 1: pull down to refresh. The header moved
                // INSIDE the ListView (no more Column + Expanded), so you
                // can pull from anywhere on the list.
                return RefreshIndicator(
                  onRefresh: () async {
                    _reload(); // fetch again, same as the refresh button
                    await _future; // spinner stays until data/error is back
                  },
                  child: ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          '${times.gregorianDate} · Malaysia method',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      for (final (name, time, icon) in rows)
                        // Homework 1: swipe a row RIGHT (startToEnd) to pin
                        // it. confirmDismiss pins it and answers false, so
                        // the row snaps back instead of being removed.
                        Dismissible(
                          key: ValueKey(name),
                          direction: DismissDirection.startToEnd,
                          background: Container(
                            color: Colors.green.shade400,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 24),
                            child: Icon(
                              name == pinned
                                  ? Icons.push_pin_outlined
                                  : Icons.push_pin,
                              color: Colors.white,
                            ),
                          ),
                          confirmDismiss: (_) async {
                            _togglePin(name, times.gregorianDate);
                            return false;
                          },
                          child: name == nextName
                              ? Card(
                                  color: scheme.primaryContainer,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  child: ListTile(
                                    leading: Icon(
                                      icon,
                                      color: scheme.onPrimaryContainer,
                                    ),
                                    title: Text(
                                      '$name · next',
                                      style: TextStyle(
                                        color: scheme.onPrimaryContainer,
                                      ),
                                    ),
                                    subtitle: name == pinned
                                        ? Text(
                                            'Pinned for today',
                                            style: TextStyle(
                                              color: scheme.onPrimaryContainer,
                                            ),
                                          )
                                        : null,
                                    trailing: Text(
                                      time,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: scheme.onPrimaryContainer,
                                          ),
                                    ),
                                  ),
                                )
                              : ListTile(
                                  leading: Icon(icon),
                                  title: Text(name),
                                  subtitle: name == pinned
                                      ? const Text('Pinned for today')
                                      : null,
                                  trailing: Text(
                                    time,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
