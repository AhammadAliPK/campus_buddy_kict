import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  final _player = AudioPlayer();
  late Future<PrayerTimes> _future;
  bool _fajrReminderOn = false;

  String selectedCity = 'Kuala Lumpur';
  List<(String, String, IconData)> pinnedRows = [];

  @override
  void initState() {
    super.initState();
    _future = _service.fetchK1Times(selectedCity);
    _loadSavedCity();
    _loadReminderStatus();
  }

  void _reload() => setState(() {
    _future = _service.fetchK1Times(selectedCity);

    final player = AudioPlayer();
    player.play(AssetSource('sounds/bell.mp3'));
  });

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  // Function to change city
  void _changeCity(String city) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('selectedCity', city);

    if (!mounted) return;

    setState(() {
      selectedCity = city;
      _future = _service.fetchK1Times(city);
    });
  }

  // Function to saved the selected city
  Future<void> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();

    final savedCity = prefs.getString('selectedCity');

    const availableCities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru', 'Kedah'];

    if (savedCity != null && availableCities.contains(savedCity) && mounted) {
      setState(() {
        selectedCity = savedCity;
        _future = _service.fetchK1Times(selectedCity);
      });
    }
  }

  // Highlight the next prayer
  int _getNextPrayerIndex(List<(String, String, IconData)> rows) {
    final now = DateTime.now();

    for (int i = 0; i < rows.length; i++) {
      if (rows[i].$2 == '-') continue;
      final timeParts = rows[i].$2.split(':');

      final h = int.parse(timeParts[0]);
      final m = int.parse(timeParts[1]);

      final prayerTime = DateTime(now.year, now.month, now.day, h, m);

      if (prayerTime.isAfter(now)) {
        return i;
      }
    }

    return -1;
  }

  // Prayer countdown
  String _getCountdown(List<(String, String, IconData)> rows) {
    final now = DateTime.now();

    for (final row in rows) {
      if (row.$2 == '-') continue;
      final parts = row.$2.split(":");

      final h = int.parse(parts[0]);
      final m = int.parse(parts[1]);

      final prayerTimes = DateTime(now.year, now.month, now.day, h, m);

      if (prayerTimes.isAfter(now)) {
        final difference = prayerTimes.difference(now);

        final hours = difference.inHours;
        final minutes = difference.inMinutes % 60;

        return '${row.$1} in ${hours}h ${minutes}m';
      }
    }

    return "-";
  }

  // Reminder

  Future<void> _toggleFajrReminder(String fajrTime) async {
    // If reminder is already enabled, disable it
    if (_fajrReminderOn) {
      await ReminderService.cancel(1001);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('fajrReminderOn', false);

      if (!mounted) return;

      setState(() {
        _fajrReminderOn = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Fajr reminder disabled.')));

      return;
    }

    // Request notification permission
    final granted = await ReminderService.requestNotificationsPermission();

    if (!mounted) return;

    if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            Theme.of(context).platform == TargetPlatform.iOS
                ? 'Notifications denied. Go to Settings -> Notifications -> '
                      'Campus Buddy KICT to enable them.'
                : 'Notifications denied. Go to Settings -> Apps -> '
                      'Campus Buddy KICT -> Notifications to enable them.',
          ),
        ),
      );

      return;
    }

    // Get Fajr time
    final parts = fajrTime.split(':');

    final prayerTime = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );

    // Schedule daily reminder
    await ReminderService.scheduleDailyPrayer('Fajr', prayerTime);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('fajrReminderOn', true);

    if (!mounted) return;

    setState(() {
      _fajrReminderOn = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Daily Fajr reminder enabled!')),
    );
  }

  // Save reminder
  Future<void> _loadReminderStatus() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      _fajrReminderOn = prefs.getBool('fajrReminderOn') ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times'),
        actions: [
          IconButton(
            icon: Icon(
              _fajrReminderOn
                  ? Icons.notifications_active
                  : Icons.notifications_none,
            ),
            tooltip: 'Daily Fajr reminder',
            onPressed: () async {
              try {
                final times = await _future;

                if (!mounted) return;

                await _toggleFajrReminder(times.fajr);
              } catch (_) {
                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Unable to load Fajr time. Please try again.',
                    ),
                  ),
                );
              }
            },
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: FutureBuilder(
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
          final rows = [
            ('Imsak', times.imsak, Icons.nightlight),
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Sunset', times.sunset, Icons.wb_twilight),
            ('Isha', times.isha, Icons.dark_mode),
          ];
          final nextPrayerIndex = _getNextPrayerIndex(rows);
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${times.gregorianDate} · Malaysian method',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      DropdownButton<String>(
                        value: selectedCity,
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(
                            value: 'Kuala Lumpur',
                            child: Text('KL'),
                          ),
                          DropdownMenuItem(
                            value: 'Kuantan',
                            child: Text('Kuantan'),
                          ),
                          DropdownMenuItem(
                            value: 'Johor Bahru',
                            child: Text('Johor Bahru'),
                          ),
                          DropdownMenuItem(
                            value: 'Kedah',
                            child: Text('Kedah'),
                          ),
                        ],
                        onChanged: (city) {
                          if (city != null) {
                            _changeCity(city);
                          }
                        },
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _getCountdown(rows),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ),

                for (final (name, time, icon) in [
                  ...pinnedRows,
                  ...rows.where(
                    (row) => !pinnedRows.any((pinned) => pinned.$1 == row.$1),
                  ),
                ])
                  Dismissible(
                    key: ValueKey('$name-${pinnedRows.length}'),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      color: Colors.green,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 20),
                      child: const Icon(Icons.push_pin, color: Colors.white),
                    ),
                    onDismissed: (_) {
                      setState(() {
                        pinnedRows.removeWhere((row) => row.$1 == name);
                        pinnedRows.insert(0, (name, time, icon));
                      });
                    },
                    child: ListTile(
                      leading: Icon(icon),
                      title: Text(name),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (pinnedRows.any((row) => row.$1 == name))
                            const Icon(Icons.push_pin, color: Colors.green),
                          const SizedBox(width: 8),
                          Text(
                            time,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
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
