import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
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
  static const int _fajrNotificationId = 1001;
  static const String _fajrPrefKey = 'fajr_reminder_on';

  final _service = PrayerService();
  final _player = AudioPlayer();
  late Future<PrayerTimes> _future;

  String _selectedCity = 'Kuala Lumpur';
  String? _pinnedName;
  bool _fajrReminderOn = false;
  bool _notificationsEnabled = true;

  static const _cities = [
    'Kuala Lumpur',
    'Kuantan',
    'Johor Bahru',
    'George Town',
  ];

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(_selectedCity);
    _loadPrefsAndPermission();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _loadPrefsAndPermission() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCity = prefs.getString('prayer_city');
    final savedFajr = prefs.getBool(_fajrPrefKey) ?? false;
    final enabled = await ReminderService.areNotificationsEnabled();

    if (!mounted) return;
    setState(() {
      _fajrReminderOn = savedFajr && enabled;
      _notificationsEnabled = enabled;
      if (savedCity != null &&
          _cities.contains(savedCity) &&
          savedCity != _selectedCity) {
        _selectedCity = savedCity;
        _future = _service.fetchTimes(_selectedCity);
      }
    });
  }

  Future<void> _checkNotificationPermission() async {
    var enabled = await ReminderService.areNotificationsEnabled();
    if (!enabled) {
      await ReminderService.requestPermission();
      enabled = await ReminderService.areNotificationsEnabled();
    }
    if (!mounted) return;
    setState(() => _notificationsEnabled = enabled);
    if (!enabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enable notifications in Settings → Apps → Campus Buddy KICT → Notifications.',
          ),
        ),
      );
    }
  }

  (int, int)? _parseHourMinute(String time) {
    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(time);
    if (match == null) return null;
    return (int.parse(match.group(1)!), int.parse(match.group(2)!));
  }

  Future<void> _scheduleFajr(String fajrTime) async {
    final hm = _parseHourMinute(fajrTime);
    if (hm == null) return;
    await ReminderService.scheduleDaily(
      id: _fajrNotificationId,
      title: 'Fajr Prayer · $_selectedCity',
      body: 'It is time for Fajr ($fajrTime).',
      hour: hm.$1,
      minute: hm.$2,
    );
  }

  Future<void> _toggleFajrReminder(bool value, String fajrTime) async {
    final prefs = await SharedPreferences.getInstance();

    if (!value) {
      await ReminderService.cancel(_fajrNotificationId);
      await prefs.setBool(_fajrPrefKey, false);
      if (!mounted) return;
      setState(() => _fajrReminderOn = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Daily Fajr reminder turned off')),
      );
      return;
    }

    var enabled = await ReminderService.areNotificationsEnabled();
    if (!enabled) {
      await ReminderService.requestPermission();
      enabled = await ReminderService.areNotificationsEnabled();
    }

    if (!enabled) {
      if (!mounted) return;
      setState(() {
        _notificationsEnabled = false;
        _fajrReminderOn = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are off. Turn them on in Settings → Apps → Campus Buddy KICT → Notifications.',
          ),
        ),
      );
      return;
    }

    await _scheduleFajr(fajrTime);
    await prefs.setBool(_fajrPrefKey, true);
    if (!mounted) return;
    setState(() {
      _notificationsEnabled = true;
      _fajrReminderOn = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Daily Fajr reminder set for $fajrTime ($_selectedCity)'),
      ),
    );
  }

  Future<void> _changeCity(String? newCity) async {
    if (newCity == null || newCity == _selectedCity) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('prayer_city', newCity);
    final next = _service.fetchTimes(newCity);
    setState(() {
      _selectedCity = newCity;
      _future = next;
    });
    next.then((times) {
      if (_fajrReminderOn && mounted) {
        _scheduleFajr(times.fajr);
      }
    }).catchError((_) {});
  }

  void _reload() {
    final next = _service.fetchTimes(_selectedCity);
    setState(() {
      _future = next;
    });
    next.then((times) {
      if (mounted) {
        _player.play(AssetSource('sounds/bell.mp3'));
        if (_fajrReminderOn) {
          _scheduleFajr(times.fajr);
        }
      }
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Prayer times · $_selectedCity'),
        actions: [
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
          final rows = <(String, String, IconData)>[
            ('Imsak', times.imsak, Icons.nights_stay_outlined),
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Sunset', times.sunset, Icons.wb_twilight),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          final now = DateTime.now();
          final nowMinutes = now.hour * 60 + now.minute;

          String? nextPrayer;
          int? diffMinutes;

          for (final (name, time, _) in rows) {
            final hm = _parseHourMinute(time);
            if (hm != null) {
              final rowMinutes = hm.$1 * 60 + hm.$2;
              if (rowMinutes > nowMinutes) {
                nextPrayer = name;
                diffMinutes = rowMinutes - nowMinutes;
                break;
              }
            }
          }

          if (_pinnedName != null) {
            final pinnedIndex = rows.indexWhere((r) => r.$1 == _pinnedName);
            if (pinnedIndex != -1) {
              final pinnedRow = rows.removeAt(pinnedIndex);
              rows.insert(0, pinnedRow);
            }
          }

          final String statusLine;
          if (nextPrayer != null && diffMinutes != null) {
            final h = diffMinutes ~/ 60;
            final m = diffMinutes % 60;
            statusLine = '$nextPrayer in ${h}h ${m}m';
          } else {
            statusLine = 'All prayers for today have passed';
          }

          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                if (!_notificationsEnabled)
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    margin: const EdgeInsets.only(top: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Icon(
                            Icons.notifications_off_outlined,
                            color: Theme.of(context)
                                .colorScheme
                                .onErrorContainer,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Notifications are disabled. Enable them in phone Settings for Fajr and class reminders.',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onErrorContainer,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _checkNotificationPermission,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Text(
                    statusLine,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${times.gregorianDate} · Malaysia',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      DropdownButton<String>(
                        value: _selectedCity,
                        items: _cities
                            .map((city) => DropdownMenuItem(
                                  value: city,
                                  child: Text(city),
                                ))
                            .toList(),
                        onChanged: _changeCity,
                      ),
                    ],
                  ),
                ),
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: SwitchListTile(
                    secondary: Icon(
                      _fajrReminderOn
                          ? Icons.notifications_active
                          : Icons.notifications_none,
                    ),
                    title: const Text('Daily Fajr reminder'),
                    subtitle: Text('Repeats every day at ${times.fajr}'),
                    value: _fajrReminderOn,
                    onChanged: (val) => _toggleFajrReminder(val, times.fajr),
                  ),
                ),
                for (final (name, time, icon) in rows)
                  Dismissible(
                    key: ValueKey('${name}_${name == _pinnedName}'),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      color: Theme.of(context).colorScheme.primary,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 24),
                      child: const Icon(Icons.push_pin, color: Colors.white),
                    ),
                    onDismissed: (_) {
                      setState(() => _pinnedName = name);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('$name pinned to top')),
                      );
                    },
                    child: name == nextPrayer
                        ? Card(
                            color:
                                Theme.of(context).colorScheme.primaryContainer,
                            child: ListTile(
                              leading: Icon(icon),
                              title: Row(
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (name == _pinnedName) ...[
                                    const SizedBox(width: 6),
                                    const Icon(Icons.push_pin, size: 16),
                                  ],
                                ],
                              ),
                              trailing: Text(
                                time,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                          )
                        : ListTile(
                            leading: Icon(icon),
                            title: Row(
                              children: [
                                Text(name),
                                if (name == _pinnedName) ...[
                                  const SizedBox(width: 6),
                                  const Icon(Icons.push_pin, size: 16),
                                ],
                              ],
                            ),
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
    );
  }
}