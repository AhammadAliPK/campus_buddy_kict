import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

  final List<String> _cities = ['Kuala Lumpur', 'Shah Alam', 'Johor Bahru'];

  static const int _fajrReminderId = 1001;

  String _selectedCity = 'Kuala Lumpur';
  String? _pinnedPrayer;

  bool _fajrReminderOn = false;

  late Future<PrayerTimes> _future;

  DateTime _getPrayerDateTime(String time, DateTime date) {
    final cleanTime = time.split(' ').first;
    final parts = cleanTime.split(':');

    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  @override
  void initState() {
    super.initState();

    _future = _service.fetchPrayerTimes(_selectedCity);

    _loadSavedCity();
    _loadFajrReminderState();
  }

  Future<void> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCity = prefs.getString('selected_city');

    if (savedCity != null && _cities.contains(savedCity)) {
      if (!mounted) return;

      setState(() {
        _selectedCity = savedCity;
        _future = _service.fetchPrayerTimes(_selectedCity);
      });
    }
  }

  Future<void> _loadFajrReminderState() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      _fajrReminderOn = prefs.getBool('fajr_reminder_on') ?? false;
    });
  }

  Future<void> _changeCity(String city) async {
    setState(() {
      _selectedCity = city;
      _future = _service.fetchPrayerTimes(city);
      _pinnedPrayer = null;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_city', city);
  }

  void _reload() {
    final player = AudioPlayer();
    player.play(AssetSource('sounds/bell.mp3'));

    setState(() {
      _future = _service.fetchPrayerTimes(_selectedCity);
    });
  }

  void _showPermissionDeniedMessage() {
    final message = Platform.isAndroid
        ? 'Notifications are disabled. Enable them in Settings → Apps → Campus Buddy KICT → Notifications.'
        : 'Notifications are disabled. Enable them in Settings → Notifications → Campus Buddy KICT.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 6)),
    );
  }

  Future<void> _toggleFajrReminder(String fajrTime) async {
    try {
      if (_fajrReminderOn) {
        await ReminderService.cancel(_fajrReminderId);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('fajr_reminder_on', false);

        if (!mounted) return;

        setState(() {
          _fajrReminderOn = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Daily Fajr reminder disabled.')),
        );
      } else {
        final permissionGranted = await ReminderService.requestPermission();

        if (!mounted) return;

        if (!permissionGranted) {
          _showPermissionDeniedMessage();
          return;
        }

        final now = DateTime.now();

        var reminderTime = _getPrayerDateTime(fajrTime, now);

        if (!reminderTime.isAfter(now)) {
          reminderTime = reminderTime.add(const Duration(days: 1));
        }

        await ReminderService.scheduleDaily(
          _fajrReminderId,
          'Fajr at $fajrTime',
          'It is time for Fajr prayer.',
          reminderTime,
        );

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('fajr_reminder_on', true);

        if (!mounted) return;

        setState(() {
          _fajrReminderOn = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Daily Fajr reminder set for $fajrTime.')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update Fajr reminder: $e')),
      );
    }
  }

  Widget _buildReminderButton(String fajrTime) {
    return IconButton(
      tooltip: _fajrReminderOn
          ? 'Turn off Fajr reminder'
          : 'Turn on Fajr reminder',
      icon: Icon(
        _fajrReminderOn ? Icons.notifications_active : Icons.notifications_none,
      ),
      onPressed: () => _toggleFajrReminder(fajrTime),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PrayerTimes>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: Text('Prayer times · $_selectedCity')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: Text('Prayer times · $_selectedCity')),
            body: Center(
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

        if (_pinnedPrayer != null) {
          final index = rows.indexWhere((row) => row.$1 == _pinnedPrayer);

          if (index != -1) {
            final pinned = rows.removeAt(index);
            rows.insert(0, pinned);
          }
        }

        final now = DateTime.now();

        final upcomingPrayers = rows.where((row) {
          final isPrayer = [
            'Fajr',
            'Dhuhr',
            'Asr',
            'Maghrib',
            'Isha',
          ].contains(row.$1);

          final prayerDateTime = _getPrayerDateTime(row.$2, now);

          return isPrayer && prayerDateTime.isAfter(now);
        }).toList();

        upcomingPrayers.sort((a, b) {
          return _getPrayerDateTime(
            a.$2,
            now,
          ).compareTo(_getPrayerDateTime(b.$2, now));
        });

        final nextPrayer = upcomingPrayers.isNotEmpty
            ? upcomingPrayers.first
            : null;

        final nextPrayerTime = nextPrayer != null
            ? _getPrayerDateTime(nextPrayer.$2, now)
            : null;

        final remaining = nextPrayerTime != null
            ? nextPrayerTime.difference(now)
            : Duration.zero;

        final countdownHours = remaining.inHours;
        final countdownMinutes = remaining.inMinutes % 60;

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Prayer times · $_selectedCity'),
                if (nextPrayer != null)
                  Text(
                    '${nextPrayer.$1} in ${countdownHours}h ${countdownMinutes}m',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
            actions: [
              _buildReminderButton(times.fajr),
              IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedCity,
                    decoration: const InputDecoration(
                      labelText: 'Select city',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.location_city),
                    ),
                    items: _cities.map((city) {
                      return DropdownMenuItem<String>(
                        value: city,
                        child: Text(city),
                      );
                    }).toList(),
                    onChanged: (city) {
                      if (city != null) {
                        _changeCity(city);
                      }
                    },
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${times.gregorianDate} · Malaysia method',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),

                for (final (name, time, icon) in rows)
                  Dismissible(
                    key: ValueKey(name),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 20),
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      color: Colors.green.shade100,
                      child: const Icon(Icons.push_pin, color: Colors.green),
                    ),
                    confirmDismiss: (direction) async {
                      setState(() {
                        _pinnedPrayer = name;
                      });

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('$name pinned to the top')),
                      );

                      return false;
                    },
                    child: Card(
                      color: nextPrayer != null && name == nextPrayer.$1
                          ? Colors.green.shade100
                          : null,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: ListTile(
                        leading: Icon(icon),
                        title: Row(
                          children: [
                            Text(
                              name,
                              style: TextStyle(
                                fontWeight:
                                    nextPrayer != null && name == nextPrayer.$1
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                            if (_pinnedPrayer == name) ...[
                              const SizedBox(width: 6),
                              Icon(
                                Icons.push_pin,
                                size: 16,
                                color: Colors.green.shade700,
                              ),
                            ],
                          ],
                        ),
                        trailing: Text(
                          time,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
