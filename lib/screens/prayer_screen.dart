import 'package:audioplayers/audioplayers.dart'; // <- ADD (Week 10 Step 18)
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart'; // ← NEW (HW 8)
import 'package:shared_preferences/shared_preferences.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  late Future<PrayerTimes> _future;

  // Homework 1: the cities to choose from. null = saved city not read yet.
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];
  static const _cityKey = 'prayer_city';
  String? _city;

  // ← NEW (homework 8.1): daily Fajr reminder, remembered like the city
  static const _fajrKey = 'fajr_reminder';
  static const _fajrId = 7001; // its own notification number
  bool _fajrOn = false;
  PrayerTimes? _latest; // newest times we have, for the reminder

  // <- ADD (Week 10 Step 18): ONE player kept in the State (the lab's
  // `final player = AudioPlayer()` inside _reload makes a new one on every
  // refresh and never frees it). Made on first use, freed in dispose.
  AudioPlayer? _player;

  @override
  void initState() {
    super.initState();
    _future = _loadFirst(); // in a FIELD, so build never re-fetches
  }

  @override
  void dispose() {
    _player?.dispose(); // <- ADD
    super.dispose();
  }

  void _chime() {
    final player = _player ??= AudioPlayer();
    // AssetSource starts inside assets/ -> 'sounds/...', no 'assets/' prefix.
    // .wav: generated for you; download a bell.mp3 and change this if you like
    player.play(AssetSource('sounds/bell.wav')).catchError((Object e) {
      debugPrint('PrayerScreen: chime failed — $e');
    });
  }

  // Homework 3: read the saved city, then fetch its times.
  Future<PrayerTimes> _loadFirst() async {
    var city = _cities.first;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_cityKey);
      if (_cities.contains(saved)) city = saved!;
      _fajrOn = prefs.getBool(_fajrKey) ?? false; // ← NEW (HW 8.1)
    } catch (e) {
      debugPrint('PrayerScreen: could not read the saved city — $e');
    }
    if (mounted) setState(() => _city = city);
    return _fetch(city); // ← CHANGED (HW 8.1): was _service.fetchTimes
  }

  // ← NEW (HW 8.1): every fetch goes through here. Fajr moves a little
  // each day, so whenever fresh times arrive and the reminder is on, it is
  // re-set to today's time (same id = replaces the old one).
  Future<PrayerTimes> _fetch(String city) =>
      _service.fetchTimes(city).then((times) {
        _latest = times;
        if (_fajrOn) _scheduleDaily('Fajr', times.fajr, city);
        return times;
      });

  // ← NEW (HW 8.1): '{name} at {time}', every day. false = no usable time.
  Future<bool> _scheduleDaily(String name, String time, String city) async {
    final parts = time.split(':'); // '05:58' (or '—' if the API had none)
    final h = parts.length == 2 ? int.tryParse(parts[0]) : null;
    final m = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (h == null || m == null) return false;
    try {
      await ReminderService.scheduleDaily(
        _fajrId,
        '$name at $time',
        'Time for $name in $city',
        h,
        m,
      );
      return true;
    } catch (e) {
      debugPrint('PrayerScreen: could not schedule $name — $e');
      return false;
    }
  }

  void _snack(String text, {int seconds = 4}) => ScaffoldMessenger.of(context)
      .showSnackBar(
        SnackBar(
          content: Text(text),
          duration: Duration(seconds: seconds),
        ),
      );

  // ← NEW (HW 8.1): the alarm button in the AppBar
  Future<void> _toggleFajr() async {
    final turnOn = !_fajrOn;
    final times = _latest;
    final city = _city;
    if (turnOn) {
      if (times == null || city == null) {
        _snack("Wait for today's times to load first");
        return;
      }
      // homework 2: never fail silently
      final problem = await ReminderService.problem();
      if (!mounted) return;
      if (problem != null) {
        _snack(problem, seconds: 8);
        return;
      }
      if (!await _scheduleDaily('Fajr', times.fajr, city)) {
        if (mounted) _snack('Could not set the Fajr reminder');
        return;
      }
    } else {
      await ReminderService.cancel(_fajrId).catchError((Object e) {
        debugPrint('PrayerScreen: could not cancel Fajr — $e');
      });
    }
    if (!mounted) return;
    setState(() => _fajrOn = turnOn);
    _snack(
      turnOn
          ? 'Daily Fajr reminder on — next at ${times!.fajr}'
          : 'Daily Fajr reminder off',
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_fajrKey, turnOn);
    } catch (e) {
      debugPrint('PrayerScreen: could not save the Fajr setting — $e');
    }
  }

  void _reload() {
    final city = _city;
    if (city == null) return; // still reading the saved city
    setState(() {
      // <- UPDATE (Week 10 Step 18): chime when fresh data ARRIVES — not at
      // the tap (data isn't back yet) and not in build (rebuilds would replay)
      _future = _fetch(city).then((times) {
        if (mounted) _chime();
        return times;
      });
    });
  }

  // Homework 1 + 3: show the new city's times and remember the choice.
  Future<void> _pickCity(String city) async {
    setState(() {
      _city = city;
      _future = _fetch(city); // ← CHANGED (HW 8.1): reminder follows city
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cityKey, city);
    } catch (e) {
      debugPrint('PrayerScreen: could not save the city — $e');
    }
  }

  // These are times in the list, but not prayers.
  static const _notPrayers = {'Imsak', 'Sunrise', 'Sunset'};

  List<(String, String, IconData)> _rows(PrayerTimes times) => [
    ('Imsak', times.imsak, Icons.no_food), // ← NEW (homework 2)
    ('Fajr', times.fajr, Icons.nightlight),
    ('Sunrise', times.sunrise, Icons.wb_sunny),
    ('Dhuhr', times.dhuhr, Icons.wb_sunny),
    ('Asr', times.asr, Icons.wb_cloudy),
    ('Sunset', times.sunset, Icons.wb_twilight), // ← NEW (homework 2)
    ('Maghrib', times.maghrib, Icons.brightness_3),
    ('Isha', times.isha, Icons.dark_mode),
  ];

  // Step 7: how many minutes from now until 'HH:MM' today.
  // Negative = already passed. null = no time (the '—' dash).
  int? _minutesUntil(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final h = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    final now = DateTime.now();
    return (h * 60 + m) - (now.hour * 60 + now.minute);
  }

  // Step 7: name of the first prayer still ahead of now (null after Isha).
  String? _nextPrayer(PrayerTimes times) {
    for (final (name, time, _) in _rows(times)) {
      final left = _minutesUntil(time);
      if (_notPrayers.contains(name)) continue;
      if (left != null && left > 0) return name;
    }
    return null;
  }

  // Step 8: "Asr in 2h 15m"
  String _countdown(PrayerTimes times) {
    final next = _nextPrayer(times);
    if (next == null) return 'No more prayers today';
    final (_, time, _) = _rows(times).firstWhere((r) => r.$1 == next);
    final left = _minutesUntil(time)!;
    return '$next in ${left ~/ 60}h ${left % 60}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Prayer times'), // the dropdown shows the city
            FutureBuilder<PrayerTimes>(
              // Step 8: same _future, so this is not a second request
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
          IconButton(
            // ← NEW (homework 8.1): daily Fajr reminder on/off
            icon: Icon(_fajrOn ? Icons.alarm_on : Icons.alarm_add),
            tooltip: _fajrOn ? 'Fajr reminder on' : 'Remind me at Fajr daily',
            onPressed: _toggleFajr,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: Column(
        children: [
          Padding(
            // ← NEW (homework 1): stays visible while loading and on errors
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButton<String>(
              isExpanded: true,
              value: _city,
              hint: const Text('City'),
              items: [
                for (final c in _cities)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: _city == null ? null : (c) => _pickCity(c!),
            ),
          ),
          Expanded(
            child: FutureBuilder<PrayerTimes>(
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
                final next = _nextPrayer(times);
                // ← CHANGED (Week 9 Step 1): Column + Expanded are gone, the
                // header moved inside the ListView, all wrapped in a
                // RefreshIndicator so pulling anywhere on the list refreshes
                return RefreshIndicator(
                  onRefresh: () async {
                    _reload(); // fetch again — same as the ⟳ button
                    await _future; // spinner stays until data/error is back
                  },
                  child: ListView(
                    // lets you pull even when the rows don't fill the screen
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          '${times.gregorianDate} · Malaysia method',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      // the lab's plain ListTile, kept as _prayerRow so the
                      // Week 8 "next prayer" highlight still works
                      for (final (name, time, icon) in _rows(times))
                        _prayerRow(name, time, icon, isNext: name == next),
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

  Widget _prayerRow(
    String name,
    String time,
    IconData icon, {
    required bool isNext,
  }) {
    final tile = ListTile(
      leading: Icon(icon),
      title: Text(name),
      trailing: Text(
        time,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
    if (!isNext) return tile;
    return Card(
      // Step 7: the next prayer stands out
      color: Theme.of(context).colorScheme.primaryContainer,
      child: tile,
    );
  }
}
