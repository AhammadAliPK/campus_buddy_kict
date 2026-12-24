import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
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
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];
  static const _dailyReminderId = 4311;

  final _service = PrayerService();
  final _player = AudioPlayer();
  String _city = _cities.first;
  String? _pinnedPrayer;
  PrayerTimes? _latestTimes;
  bool _dailyReminderOn = false;
  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadTimes(_city);
    _loadSavedCity();
  }

  Future<PrayerTimes> _loadTimes(String city) async {
    final times = await _service.fetchTimes(city);
    _latestTimes = times;
    return times;
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('prayer_city');
    if (saved != null && _cities.contains(saved) && mounted) {
      setState(() {
        _city = saved;
        _future = _loadTimes(_city);
      });
    }
  }

  Future<void> _changeCity(String? city) async {
    if (city == null) return;
    setState(() {
      _city = city;
      _future = _loadTimes(_city);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('prayer_city', city);
  }

  Future<void> _toggleDailyFajrReminder() async {
    final enabled = await ReminderService.checkNotificationsEnabled();
    if (!mounted) return;
    if (!enabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are off. Enable them in Settings → Apps → '
            'Campus Buddy KICT → Notifications (iPhone: Settings → '
            'Notifications → Campus Buddy KICT).',
          ),
        ),
      );
      return;
    }
    final times = _latestTimes;
    if (times == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Load prayer times first')),
      );
      return;
    }
    try {
      if (_dailyReminderOn) {
        await ReminderService.cancel(_dailyReminderId);
      } else {
        final parts = times.fajr.split(':');
        final hour = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
        final minute = parts.length > 1 ? int.tryParse(parts[1]) : null;
        if (hour == null || minute == null) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Fajr time is unavailable')),
          );
          return;
        }
        await ReminderService.scheduleDaily(
          _dailyReminderId,
          'Fajr',
          '${times.fajr} — time for Fajr',
          hour,
          minute,
        );
      }
      if (!mounted) return;
      setState(() => _dailyReminderOn = !_dailyReminderOn);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _dailyReminderOn
                ? 'Daily Fajr reminder on (${times.fajr})'
                : 'Daily Fajr reminder off',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update reminder: $e')),
      );
    }
  }

  Future<void> _reload() async {
    final next = _loadTimes(_city);
    setState(() {
      _future = next;
    });
    try {
      await next;
      if (mounted) {
        await _player.play(AssetSource('sounds/bell.mp3'));
      }
    } catch (_) {
      // The FutureBuilder shows the error branch.
    }
  }

  String _nextPrayerName(List<(String, String, IconData)> rows) {
    const skip = {'Sunrise', 'Imsak', 'Sunset'};
    final now = DateTime.now();
    for (final (name, time, _) in rows) {
      if (skip.contains(name)) continue;
      final parts = time.split(':');
      if (parts.length < 2) continue;
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h == null || m == null) continue;
      final when = DateTime(now.year, now.month, now.day, h, m);
      if (when.isAfter(now)) return name;
    }
    return 'Fajr';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times · KL'),
        actions: [
          IconButton(
            icon: Icon(
              _dailyReminderOn
                  ? Icons.notifications_active
                  : Icons.notifications_none,
            ),
            tooltip: 'Daily Fajr reminder',
            onPressed: _toggleDailyFajrReminder,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                const Icon(Icons.location_city),
                const SizedBox(width: 8),
                const Text('City'),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _city,
                  items: _cities
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: _changeCity,
                ),
              ],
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
                final rows = <(String, String, IconData)>[
                  ('Fajr', times.fajr, Icons.nightlight),
                  ('Sunrise', times.sunrise, Icons.wb_sunny),
                  ('Dhuhr', times.dhuhr, Icons.wb_sunny),
                  ('Asr', times.asr, Icons.wb_cloudy),
                  ('Maghrib', times.maghrib, Icons.brightness_3),
                  ('Isha', times.isha, Icons.dark_mode),
                  ('Imsak', times.imsak, Icons.hourglass_bottom),
                  ('Sunset', times.sunset, Icons.wb_twilight),
                ];
                if (_pinnedPrayer != null) {
                  final pinnedIndex = rows.indexWhere(
                    (r) => r.$1 == _pinnedPrayer,
                  );
                  if (pinnedIndex > 0) {
                    final pinned = rows.removeAt(pinnedIndex);
                    rows.insert(0, pinned);
                  }
                }
                final nextName = _nextPrayerName(rows);
                return RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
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
                            color: Colors.green.shade400,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 24),
                            child: const Icon(
                              Icons.push_pin,
                              color: Colors.white,
                            ),
                          ),
                          confirmDismiss: (_) async {
                            setState(() => _pinnedPrayer = name);
                            return false;
                          },
                          child: name == nextName
                              ? Card(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.primaryContainer,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  child: ListTile(
                                    leading: Icon(icon),
                                    title: Text(name),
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
                                )
                              : ListTile(
                                  leading: Icon(icon),
                                  title: Text(name),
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
