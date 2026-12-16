import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show DateTimeComponents;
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
  static const _cityKey = 'prayer_city';
  static const _fajrKey = 'fajr_reminder'; // Assignment 8 HW1
  static const _fajrId = 1; // the notification id of the daily Fajr reminder

  final _service = PrayerService();
  final _player = AudioPlayer(); // Week 10 — the chime
  late Future<PrayerTimes> _future;

  // Assignment 6 — the screen state remembers the chosen city.
  String _city = PrayerService.cities.first;

  // Assignment 7 HW1 — the prayer pinned to the top, and the date it was
  // pinned on (so the pin only lasts for today).
  String? _pinnedName;
  String? _pinnedDate;

  // Assignment 8 HW1 — daily Fajr reminder. The flag is saved in prefs,
  // because the scheduled notification itself survives a restart too.
  bool _fajrOn = false;
  String? _fajrTime; // today's Fajr for the current city, once loaded

  @override
  void initState() {
    super.initState();
    // Kept in a FIELD so a rebuild does not fire a new request.
    _future = _loadSavedCityThenFetch();
  }

  @override
  void dispose() {
    _player.dispose(); // let go of the audio resources
    super.dispose();
  }

  /// Week 10 — fetch, and play a short chime once the times arrive.
  /// The chime hangs off the FUTURE, not build(), so a rebuild never
  /// plays it again — only a real (re)load does.
  Future<PrayerTimes> _fetch(String city) async {
    final times = await _service.fetchTimes(city);
    _player.play(AssetSource('sounds/bell.mp3')); // assets/sounds/bell.mp3
    _fajrTime = times.fajr;
    // Fajr shifts by a minute or so every few days, and changes with the
    // city — so every fresh load moves the daily reminder to the new time.
    if (_fajrOn) await _scheduleFajr();
    return times;
  }

  /// Assignment 8 HW1 — '{name} at {time}' every day at Fajr.
  Future<void> _scheduleFajr() async {
    final time = _fajrTime;
    if (time == null) return;
    final parts = time.split(':');
    final now = DateTime.now();
    var when = DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
    await ReminderService.schedule(
      _fajrId,
      'Fajr at $time',
      _city,
      when,
      repeat: DateTimeComponents.time, // same time every day
    );
  }

  /// The AppBar alarm button: Fajr reminder on <-> off.
  Future<void> _toggleFajr() async {
    final messenger = ScaffoldMessenger.of(context);
    final turnOn = !_fajrOn;
    if (turnOn) {
      // Assignment 8 HW2 — never fail silently when notifications are off.
      if (!await ReminderService.isAllowed()) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Notifications are off. Turn them on in '
              '${ReminderService.settingsPath}',
            ),
          ),
        );
        return;
      }
      if (_fajrTime == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Wait for the times to load first')),
        );
        return;
      }
      await _scheduleFajr();
    } else {
      await ReminderService.cancel(_fajrId);
    }
    if (!mounted) return;
    setState(() => _fajrOn = turnOn);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            turnOn
                ? 'Daily Fajr reminder on · $_fajrTime'
                : 'Daily Fajr reminder off',
          ),
        ),
      );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_fajrKey, turnOn); // remembered after a restart
  }

  /// Stretch — read the city saved last time (if any), then fetch its times.
  Future<PrayerTimes> _loadSavedCityThenFetch() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_cityKey);
    final fajrOn = prefs.getBool(_fajrKey) ?? false; // Assignment 8 HW1
    if (mounted) setState(() => _fajrOn = fajrOn);
    if (saved != null && PrayerService.cities.contains(saved) && mounted) {
      setState(() => _city = saved);
    }
    return _fetch(_city);
  }

  void _reload() => setState(() {
    _future = _fetch(_city);
  });

  Future<void> _changeCity(String? city) async {
    if (city == null || city == _city) return;
    setState(() {
      _city = city;
      _future = _fetch(city);
    });
    // Stretch — remember the choice after the app restarts.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city);
  }

  /// "HH:MM" -> minutes since midnight, or null if it isn't a time (e.g. '—').
  int? _toMinutes(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  /// "Asr in 2h 15m"
  String _countdown(String name, int minutesLeft) {
    final h = minutesLeft ~/ 60;
    final m = minutesLeft % 60;
    if (h == 0) return '$name in ${m}m';
    return '$name in ${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times'),
        actions: [
          // Assignment 8 HW1 — daily Fajr reminder on/off
          IconButton(
            icon: Icon(_fajrOn ? Icons.alarm_on : Icons.alarm_add),
            tooltip: 'Daily Fajr reminder',
            onPressed: _toggleFajr,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: Column(
        children: [
          // Assignment 6 — city dropdown. It sits outside the FutureBuilder,
          // so it stays visible while loading and on the error screen too.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: DropdownButtonFormField<String>(
              key: ValueKey(_city), // rebuild when the saved city loads
              initialValue: _city,
              decoration: const InputDecoration(
                labelText: 'City',
                prefixIcon: Icon(Icons.location_city),
                border: OutlineInputBorder(),
              ),
              items: [
                for (final c in PrayerService.cities)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: _changeCity,
            ),
          ),
          Expanded(child: _buildTimes()),
        ],
      ),
    );
  }

  Widget _buildTimes() {
    return FutureBuilder<PrayerTimes>(
      future: _future,
      builder: (context, snapshot) {
        // State 1 — still waiting: spinner.
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        // State 2 — failed (no internet, timeout, bad status): message + Retry.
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

        // State 3 — success: the list.
        final times = snapshot.data!;
        final rows = [
          ('Imsak', times.imsak, Icons.bedtime), // Assignment 6 — new
          ('Fajr', times.fajr, Icons.nightlight),
          ('Sunrise', times.sunrise, Icons.wb_sunny),
          ('Dhuhr', times.dhuhr, Icons.wb_sunny),
          ('Asr', times.asr, Icons.wb_cloudy),
          ('Sunset', times.sunset, Icons.wb_twilight), // Assignment 6 — new
          ('Maghrib', times.maghrib, Icons.brightness_3),
          ('Isha', times.isha, Icons.dark_mode),
        ];

        // Step 7 — find the first row that is still ahead of "now".
        final now = DateTime.now();
        final nowMinutes = now.hour * 60 + now.minute;
        int? nextIndex;
        for (var i = 0; i < rows.length; i++) {
          final mins = _toMinutes(rows[i].$2);
          if (mins != null && mins > nowMinutes) {
            nextIndex = i;
            break;
          }
        }

        // Step 8 (bonus) — "Asr in 2h 15m".
        final String countdownText;
        if (nextIndex != null) {
          final left = _toMinutes(rows[nextIndex].$2)! - nowMinutes;
          countdownText = _countdown(rows[nextIndex].$1, left);
        } else {
          countdownText = 'Isha has passed · Fajr tomorrow';
        }

        // Remember the next prayer by NAME — the pin below may move rows.
        final nextName = nextIndex == null ? null : rows[nextIndex].$1;

        // Assignment 7 HW1 — the pinned row jumps to the top, today only.
        if (_pinnedName != null && _pinnedDate == times.gregorianDate) {
          final i = rows.indexWhere((r) => r.$1 == _pinnedName);
          if (i != -1) rows.insert(0, rows.removeAt(i));
        }

        final scheme = Theme.of(context).colorScheme;
        final textTheme = Theme.of(context).textTheme;

        // Week 9 Step 1 — pull down to refresh. RefreshIndicator only works
        // on something scrollable, so the Column + Expanded are gone and the
        // countdown + date header now live INSIDE the ListView.
        return RefreshIndicator(
          onRefresh: () async {
            _reload(); // fetch again — same as the ⟳ button
            try {
              await _future; // spinner stays until data/error is back
            } catch (_) {
              // no internet etc. — the FutureBuilder shows the error screen
            }
          },
          child: ListView(
            children: [
              Container(
                width: double.infinity,
                color: scheme.primaryContainer,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: Text(
                  countdownText,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '$_city · ${times.gregorianDate}',
                  style: textTheme.titleMedium,
                ),
              ),
              for (final (name, time, icon) in rows)
                _buildSwipeRow(
                  name: name,
                  time: time,
                  icon: icon,
                  isNext: name == nextName,
                  date: times.gregorianDate,
                ),
            ],
          ),
        );
      },
    );
  }

  /// Assignment 7 HW1 — swipe a row right to pin it to the top for today.
  /// Swipe the pinned row right again to unpin it.
  Widget _buildSwipeRow({
    required String name,
    required String time,
    required IconData icon,
    required bool isNext,
    required String date,
  }) {
    final pinned = name == _pinnedName && date == _pinnedDate;
    return Dismissible(
      key: ValueKey(name),
      direction: DismissDirection.startToEnd, // swipe left -> right only
      background: Container(
        color: Theme.of(context).colorScheme.secondaryContainer,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 24),
        child: Icon(pinned ? Icons.push_pin_outlined : Icons.push_pin),
      ),
      confirmDismiss: (_) async {
        setState(() {
          _pinnedName = pinned ? null : name;
          _pinnedDate = pinned ? null : date;
        });
        return false; // never really remove a prayer — the row snaps back
      },
      child: _buildRow(
        name: name,
        time: time,
        icon: icon,
        isNext: isNext,
        pinned: pinned,
      ),
    );
  }

  Widget _buildRow({
    required String name,
    required String time,
    required IconData icon,
    required bool isNext,
    bool pinned = false,
  }) {
    final labels = [if (pinned) 'Pinned', if (isNext) 'Next'];
    final tile = ListTile(
      leading: Icon(pinned ? Icons.push_pin : icon),
      title: Text(name),
      subtitle: labels.isEmpty ? null : Text(labels.join(' · ')),
      trailing: Text(
        time,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );

    if (!isNext) return tile;

    // The next prayer gets a coloured Card around it.
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: Theme.of(context).colorScheme.primaryContainer,
      child: tile,
    );
  }
}
