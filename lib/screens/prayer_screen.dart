import 'dart:async';

import 'package:campus_buddy_kict/services/reminder_service.dart';

import 'package:audioplayers/audioplayers.dart';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();

  // Assignment 8: Fajr reminder state
  bool _fajrEnabled = false;
  bool _fajrBusy = true;

  Future<void> _loadFajrStatus() async {
    try {
      final enabled = await ReminderService.isFajrEnabled();

      if (!mounted) return;

      setState(() {
        _fajrEnabled = enabled;
      });
    } catch (e) {
      debugPrint('Could not load Fajr reminder: $e');
    } finally {
      if (mounted) {
        setState(() {
          _fajrBusy = false;
        });
      }
    }
  }

  void _reminderMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleFajrReminder() async {
    if (_fajrBusy) return;

    setState(() {
      _fajrBusy = true;
    });

    try {
      if (_fajrEnabled) {
        await ReminderService.cancel(ReminderService.fajrId);

        if (!mounted) return;

        setState(() {
          _fajrEnabled = false;
        });

        _reminderMessage('Daily Fajr reminder disabled');
        return;
      }

      final allowed = await ReminderService.hasPermission();

      if (!mounted) return;

      if (!allowed) {
        _reminderMessage(
          'Notifications are disabled. Go to Settings > '
          'Apps > Campus Buddy > Notifications and allow '
          'notifications.',
        );
        return;
      }

      final future = _future;

      if (future == null) {
        _reminderMessage('Please load prayer times first.');
        return;
      }

      final times = await future;

      if (!mounted) return;

      if (future != _future) {
        _reminderMessage('Prayer times changed. Please try again.');
        return;
      }

      final minutes = _toMinutes(times.fajr);

      if (minutes == null) {
        _reminderMessage('Invalid Fajr time.');
        return;
      }

      await ReminderService.scheduleDailyFajr(minutes ~/ 60, minutes % 60);

      if (!mounted) return;

      setState(() {
        _fajrEnabled = true;
      });

      _reminderMessage('Daily Fajr reminder enabled at ${times.fajr}');
    } catch (e) {
      _reminderMessage('Could not update Fajr reminder: $e');
    } finally {
      if (mounted) {
        setState(() {
          _fajrBusy = false;
        });
      }
    }
  }

  // Week 10: Prayer audio chime
  final AudioPlayer _player = AudioPlayer();
  int _loadRequest = 0;

  Future<PrayerTimes> _fetchWithChime(String city) async {
    final request = ++_loadRequest;
    final times = await _service.fetchTimes(city);

    if (mounted && request == _loadRequest) {
      try {
        await _player.stop();

        if (mounted && request == _loadRequest) {
          await _player.play(AssetSource('sounds/bell.mp3'));
        }
      } catch (e) {
        debugPrint('Could not play prayer chime: $e');
      }
    }

    return times;
  }

  Future<PrayerTimes>? _future;
  Timer? _timer;

  final List<String> _cities = ['Kuala Lumpur', 'Kuantan', 'Putrajaya'];

  String _selectedCity = 'Kuala Lumpur';

  // Assignment 7: Pinned prayer for today
  String? _pinnedPrayer;
  DateTime? _pinnedDate;

  @override
  void initState() {
    super.initState();

    _loadSavedCity();
    _loadFajrStatus();

    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {
          if (_pinnedDate != null &&
              !DateUtils.isSameDay(_pinnedDate, DateTime.now())) {
            _pinnedPrayer = null;
            _pinnedDate = null;
          }
        });
      }
    });
  }

  // Load saved city from local storage
  Future<void> _loadSavedCity() async {
    String? savedCity;

    try {
      final prefs = await SharedPreferences.getInstance();
      savedCity = prefs.getString('selected_city');
    } catch (e) {
      debugPrint('Could not load saved city: $e');
    }

    if (!mounted) return;

    setState(() {
      if (savedCity != null && _cities.contains(savedCity)) {
        _selectedCity = savedCity;
      }

      _future = _fetchWithChime(_selectedCity);
    });
  }

  // Save selected city
  Future<void> _saveCity(String city) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_city', city);
    } catch (e) {
      debugPrint('Could not save city: $e');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_player.dispose());
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = _fetchWithChime(_selectedCity);
    });
  }

  // Week 9: Pull-to-refresh
  Future<void> _refresh() async {
    _reload();

    try {
      await _future;
    } catch (_) {
      // FutureBuilder handles the error.
    }
  }

  void _changeCity(String? city) {
    if (city == null || city == _selectedCity) return;

    setState(() {
      _selectedCity = city;
      _future = _fetchWithChime(_selectedCity);
    });

    _saveCity(city);
  }

  // Assignment 7: Pin or unpin a prayer
  void _togglePin(String name) {
    final alreadyPinned =
        _pinnedPrayer == name &&
        DateUtils.isSameDay(_pinnedDate, DateTime.now());

    setState(() {
      if (alreadyPinned) {
        _pinnedPrayer = null;
        _pinnedDate = null;
      } else {
        _pinnedPrayer = name;
        _pinnedDate = DateTime.now();
      }
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          alreadyPinned ? '$name unpinned' : '$name pinned for today',
        ),
      ),
    );
  }

  int? _toMinutes(String time) {
    final parts = time.split(':');

    if (parts.length != 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || minute == null) return null;

    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return null;
    }

    return hour * 60 + minute;
  }

  String? _nextPrayer(PrayerTimes times, DateTime now) {
    final currentMinutes = now.hour * 60 + now.minute;

    final prayers = {
      'Fajr': times.fajr,
      'Dhuhr': times.dhuhr,
      'Asr': times.asr,
      'Maghrib': times.maghrib,
      'Isha': times.isha,
    };

    for (final entry in prayers.entries) {
      final prayerMinutes = _toMinutes(entry.value);

      if (prayerMinutes != null && prayerMinutes > currentMinutes) {
        return entry.key;
      }
    }

    return null;
  }

  String _countdown(String time, DateTime now) {
    final prayerMinutes = _toMinutes(time);

    if (prayerMinutes == null) return '';

    final currentMinutes = now.hour * 60 + now.minute;
    final remaining = prayerMinutes - currentMinutes;

    if (remaining <= 0) return '';

    final hours = remaining ~/ 60;
    final minutes = remaining % 60;

    if (hours == 0) {
      return 'in ${minutes}m';
    }

    return 'in ${hours}h ${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times'),
        actions: [
          IconButton(
            tooltip: _fajrEnabled
                ? 'Disable Fajr reminder'
                : 'Enable Fajr reminder',
            icon: Icon(
              _fajrEnabled
                  ? Icons.notifications_active
                  : Icons.notifications_off_outlined,
            ),
            onPressed: _fajrBusy || _future == null
                ? null
                : _toggleFajrReminder,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _future == null ? null : _reload,
          ),
        ],
      ),
      body: _future == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedCity,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Select city',
                      prefixIcon: Icon(Icons.location_on_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: _cities.map((city) {
                      return DropdownMenuItem<String>(
                        value: city,
                        child: Text(city),
                      );
                    }).toList(),
                    onChanged: _changeCity,
                  ),
                ),

                Expanded(
                  child: FutureBuilder<PrayerTimes>(
                    future: _future,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done &&
                          !snapshot.hasData) {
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
                      final now = DateTime.now();
                      final nextPrayer = _nextPrayer(times, now);

                      final activePin = DateUtils.isSameDay(_pinnedDate, now)
                          ? _pinnedPrayer
                          : null;

                      final rows = [
                        ('Imsak', times.imsak, Icons.access_time),
                        ('Fajr', times.fajr, Icons.nightlight),
                        ('Sunrise', times.sunrise, Icons.wb_sunny),
                        ('Dhuhr', times.dhuhr, Icons.wb_sunny),
                        ('Asr', times.asr, Icons.wb_cloudy),
                        ('Sunset', times.sunset, Icons.wb_twilight),
                        ('Maghrib', times.maghrib, Icons.brightness_3),
                        ('Isha', times.isha, Icons.dark_mode),
                      ];

                      // Assignment 7: Move pinned row to top
                      if (activePin != null) {
                        final pinnedIndex = rows.indexWhere(
                          (row) => row.$1 == activePin,
                        );

                        if (pinnedIndex != -1) {
                          final pinnedRow = rows.removeAt(pinnedIndex);

                          rows.insert(0, pinnedRow);
                        }
                      }

                      // Week 9: Pull-to-refresh
                      return RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(8),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(
                                _selectedCity,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),

                            Text(
                              '${times.gregorianDate} · AlAdhan API',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),

                            const Padding(
                              padding: EdgeInsets.all(12),
                              child: Text(
                                'Swipe right to pin or unpin a prayer',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ),

                            if (snapshot.connectionState !=
                                ConnectionState.done)
                              const LinearProgressIndicator(),

                            if (snapshot.connectionState ==
                                ConnectionState.done) ...[
                              if (nextPrayer == null)
                                const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text(
                                    'No more prayers scheduled for today.',
                                    textAlign: TextAlign.center,
                                  ),
                                ),

                              for (final (name, time, icon) in rows)
                                Dismissible(
                                  key: ValueKey(name),

                                  // Swipe from left to right
                                  direction: DismissDirection.startToEnd,

                                  background: Container(
                                    color: Colors.teal,
                                    alignment: Alignment.centerLeft,
                                    padding: const EdgeInsets.only(left: 24),
                                    child: Icon(
                                      activePin == name
                                          ? Icons.push_pin_outlined
                                          : Icons.push_pin,
                                      color: Colors.white,
                                    ),
                                  ),

                                  // Pin instead of deleting
                                  confirmDismiss: (_) async {
                                    _togglePin(name);
                                    return false;
                                  },

                                  child: Card(
                                    elevation: 0,
                                    color: name == nextPrayer
                                        ? Theme.of(context)
                                              .colorScheme
                                              .primaryContainer
                                        : Colors.transparent,

                                    child: ListTile(
                                      leading: Icon(icon),

                                      title: Row(
                                        children: [
                                          Flexible(child: Text(name)),
                                          if (activePin == name) ...[
                                            const SizedBox(width: 8),
                                            const Icon(
                                              Icons.push_pin,
                                              color: Colors.teal,
                                              size: 18,
                                            ),
                                          ],
                                        ],
                                      ),

                                      subtitle: name == nextPrayer
                                          ? Text(
                                              'Next prayer · ${_countdown(time, now)}',
                                            )
                                          : activePin == name
                                          ? const Text('Pinned for today')
                                          : null,

                                      trailing: Text(
                                        time,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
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
