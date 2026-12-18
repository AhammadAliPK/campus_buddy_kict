import 'dart:async';

import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/prayer_times.dart';
import '../services/prayer_service.dart';
import '../services/reminder_service.dart';

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() =>
      _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  static const _cities = [
    'Kuala Lumpur',
    'Kuantan',
    'Johor Bahru',
  ];

  static const _cityKey = 'prayer_times_city';

  static const _pinKey = 'prayer_times_daily_pin';

  static const _prayers = {
    'Fajr',
    'Dhuhr',
    'Asr',
    'Maghrib',
    'Isha',
  };

  final _prefs = SharedPreferencesAsync();

  final _service = PrayerService();

  // Week 10: audio player.
  final _player = AudioPlayer();

  String _city = _cities.first;

  String? _pin;

  bool _fajrOn = false;
  bool _busy = true;

  PrayerTimes? _times;

  String? _error;

  Timer? _clock;

  @override
  void initState() {
    super.initState();

    _restore();

    // Update the prayer countdown every 30 seconds.
    _clock = Timer.periodic(
      const Duration(seconds: 30),
      (_) {
        if (mounted) {
          setState(() {});
        }
      },
    );
  }

  @override
  void dispose() {
    _clock?.cancel();
    _player.dispose();

    super.dispose();
  }

  void _message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
        ),
      );
  }

  // Restore the saved city, pinned prayer and reminder.
  Future<void> _restore() async {
    try {
      final city = await _prefs.getString(_cityKey);

      if (city != null && _cities.contains(city)) {
        _city = city;
      }

      _pin = await _prefs.getString(_pinKey);
    } catch (e) {
      debugPrint('Could not restore city or pin: $e');
    }

    try {
      final ids = await ReminderService.pendingIds();

      _fajrOn = ids.contains(ReminderService.fajrId);
    } catch (e) {
      _message('Could not read the Fajr reminder.');
    }

    if (mounted) {
      await _load();
    }
  }

  Future<void> _load({bool chime = false}) async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final times = await _service.fetchTimes(
        city: _city,
      );

      if (!mounted) return;

      setState(() => _times = times);

      // Assignment 8: update the daily Fajr notification
      // whenever fresh prayer times are received.
      if (_fajrOn) {
        try {
          if (await ReminderService.allowed()) {
            await ReminderService.scheduleFajr(
              times.fajr,
            );
          } else {
            _message(ReminderService.settingsMessage);
          }
        } catch (e) {
          _message(
            'Could not update the previous Fajr reminder.',
          );
        }
      }

      // Week 10: play the chime after a successful refresh.
      if (chime && mounted) {
        try {
          await _player.stop();

          if (mounted) {
            await _player.play(
              AssetSource('sounds/bell.mp3'),
            );
          }
        } catch (e) {
          _message(
            'Times refreshed, but the chime could not play.',
          );
        }
      }
    } catch (e) {
      if (!mounted) return;

      _error = e is TimeoutException
          ? 'The request timed out.'
          : e is FormatException
              ? 'Unexpected response from the server.'
              : 'Could not load times for $_city. '
                  'Check your connection.';

      _times = null;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // Week 9: pull down to refresh.
  Future<void> _reload() async {
    if (!_busy) {
      await _load(chime: true);
    }
  }

  Future<void> _changeCity(String? city) async {
    if (city == null || city == _city || _busy) {
      return;
    }

    setState(() {
      _busy = true;
      _city = city;
      _times = null;
      _error = null;
    });

    try {
      await _prefs.setString(_cityKey, city);
    } catch (e) {
      _message(
        'Could not save the city for next time.',
      );
    }

    if (mounted) {
      await _load();
    }
  }

  // Assignment 8: toggle daily Fajr reminder.
  Future<void> _toggleFajr() async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      final allowed = await ReminderService.allowed();

      if (!mounted) return;

      final time = _times?.fajr;

      if (_fajrOn) {
        await ReminderService.cancel(
          ReminderService.fajrId,
        );

        _fajrOn = false;

        _message(
          allowed
              ? 'Daily Fajr reminder off.'
              : ReminderService.settingsMessage,
        );
      } else if (!allowed) {
        // Assignment 8: permission-denied UX.
        _message(ReminderService.settingsMessage);
      } else if (time == null) {
        _message('Refresh prayer times first.');
      } else {
        await ReminderService.scheduleFajr(time);

        _fajrOn = true;

        _message(
          'Daily reminder set for Fajr at $time.',
        );
      }
    } catch (e) {
      _message(
        'Could not change the Fajr reminder. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  String _day(DateTime d) {
    return '${d.year}-${d.month}-${d.day}';
  }

  // Week 9: pin a prayer for the current day.
  Future<bool> _pinToday(String name) async {
    final pin = '${_day(DateTime.now())}|$name';

    setState(() => _pin = pin);

    try {
      await _prefs.setString(_pinKey, pin);
    } catch (e) {
      _message('Could not save the pinned prayer.');
    }

    return false;
  }

  Widget _body() {
    final times = _times;

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.wifi_off,
              size: 48,
            ),

            const SizedBox(height: 12),

            Text(
              _error!,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 12),

            FilledButton(
              onPressed: _busy ? null : _reload,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (times == null) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    final now = DateTime.now();

    final rows = <(String, String, IconData)>[
      ('Imsak', times.imsak, Icons.access_time),
      ('Fajr', times.fajr, Icons.nightlight),
      ('Sunrise', times.sunrise, Icons.wb_sunny),
      ('Dhuhr', times.dhuhr, Icons.wb_sunny),
      ('Asr', times.asr, Icons.wb_cloudy),
      ('Sunset', times.sunset, Icons.wb_twilight),
      ('Maghrib', times.maghrib, Icons.brightness_3),
      ('Isha', times.isha, Icons.dark_mode),
    ];

    String? next;

    var countdown = 'All prayers for today have passed.';

    // Identify the next prayer before moving the pinned row.
    for (final (name, time, _) in rows) {
      if (!_prayers.contains(name)) continue;

      final parts = time.split(':');

      if (parts.length != 2) continue;

      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);

      if (h == null ||
          m == null ||
          h < 0 ||
          h > 23 ||
          m < 0 ||
          m > 59) {
        continue;
      }

      final when = DateTime(
        now.year,
        now.month,
        now.day,
        h,
        m,
      );

      if (!when.isAfter(now)) continue;

      next = name;

      final minutes = (
        when.difference(now).inMilliseconds / 60000
      ).ceil();

      final left = minutes < 60
          ? '${minutes}m'
          : '${minutes ~/ 60}h ${minutes % 60}m';

      countdown = '$name in $left';

      break;
    }

    bool pinned(String name) {
      return _pin == '${_day(now)}|$name';
    }

    final index = rows.indexWhere(
      (r) => pinned(r.$1),
    );

    if (index > 0) {
      rows.insert(0, rows.removeAt(index));
    }

    final colours = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: _reload,

      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),

        children: [
          Text(
            countdown,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colours.primary,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            '${times.gregorianDate} · $_city',
            textAlign: TextAlign.center,
          ),

          const Divider(),

          for (final (name, time, icon) in rows)
            Dismissible(
              key: ValueKey(name),

              direction: DismissDirection.startToEnd,

              confirmDismiss: (_) => _pinToday(name),

              background: Container(
                color: colours.primaryContainer,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 24),
                child: const Icon(Icons.push_pin),
              ),

              child: Card(
                color: name == next
                    ? colours.primaryContainer
                    : null,

                child: ListTile(
                  leading: Icon(
                    pinned(name) ? Icons.push_pin : icon,
                  ),

                  title: Text(name),

                  subtitle: name == next
                      ? const Text('Next prayer')
                      : null,

                  trailing: Text(
                    time,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times'),

        actions: [
          // Assignment 8: daily Fajr bell.
          IconButton(
            tooltip: _fajrOn
                ? 'Cancel daily Fajr reminder'
                : 'Set daily Fajr reminder',

            icon: Icon(
              _fajrOn
                  ? Icons.notifications_active
                  : Icons.notifications_none,
            ),

            onPressed: _busy ? null : _toggleFajr,
          ),

          IconButton(
            tooltip: 'Refresh prayer times',
            icon: const Icon(Icons.refresh),
            onPressed: _busy ? null : _reload,
          ),
        ],
      ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),

            child: Row(
              children: [
                const Text('City: '),

                const SizedBox(width: 12),

                Expanded(
                  child: DropdownButton<String>(
                    value: _city,
                    isExpanded: true,

                    items: [
                      for (final city in _cities)
                        DropdownMenuItem(
                          value: city,
                          child: Text(city),
                        ),
                    ],

                    onChanged: _busy ? null : _changeCity,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _body(),
          ),
        ],
      ),
    );
  }
}