import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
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
  static const _fajrReminderId = 1001;

  final _service = PrayerService();
  final _player = AudioPlayer();
  String _selectedCity = _cities.first;
  late Future<PrayerTimes> _future;
  final List<String> _pinnedPrayers = [];
  bool _fajrReminderOn = false;
  String? _latestFajr;

  @override
  void initState() {
    super.initState();
    _future = _fetchAndChime();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<PrayerTimes> _fetchAndChime() async {
    final times = await _service.fetchTimes(_selectedCity);
    _latestFajr = times.fajr;
    await _player.play(AssetSource('sounds/bell.mp3'));
    return times;
  }

  void _reload() => setState(() {
    _future = _fetchAndChime();
  });

  void _onCityChanged(String? city) {
    if (city == null || city == _selectedCity) return;
    setState(() {
      _selectedCity = city;
      _future = _fetchAndChime();
    });
  }

  Future<void> _toggleFajrReminder() async {
    final allowed = await ReminderService.hasPermission();
    if (!allowed) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(ReminderService.permissionDeniedMessage)),
        );
      return;
    }

    if (_fajrReminderOn) {
      await ReminderService.cancel(_fajrReminderId);
      setState(() => _fajrReminderOn = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Daily Fajr reminder turned off')),
        );
      return;
    }

    final fajr = _latestFajr;
    if (fajr == null) return;
    final parts = fajr.split(':');
    final hour = int.tryParse(parts[0]) ?? 6;
    final minute = int.tryParse(parts[1]) ?? 0;

    await ReminderService.scheduleDaily(
      _fajrReminderId,
      'Prayer Reminder',
      'Fajr at $fajr',
      hour,
      minute,
    );
    setState(() => _fajrReminderOn = true);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Daily reminder set: Fajr at $fajr')),
      );
  }

  void _pinPrayer(String name) {
    setState(() {
      _pinnedPrayers.remove(name);
      _pinnedPrayers.insert(0, name);
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$name pinned to top')));
  }

  int _toMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return -1;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return h * 60 + m;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Prayer times · $_selectedCity'),
        actions: [
          IconButton(
            icon: Icon(
              _fajrReminderOn
                  ? Icons.notifications_active
                  : Icons.notifications_none,
            ),
            tooltip: 'Daily Fajr reminder',
            onPressed: _toggleFajrReminder,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('City'),
                DropdownButton<String>(
                  value: _selectedCity,
                  items: _cities
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: _onCityChanged,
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

                final now = DateTime.now();
                final nowMinutes = now.hour * 60 + now.minute;

                String? nextPrayerName;
                String countdownText = 'All prayers completed for today';

                for (final row in rows) {
                  final prayerMinutes = _toMinutes(row.$2);
                  if (prayerMinutes > nowMinutes) {
                    nextPrayerName = row.$1;
                    final diff = prayerMinutes - nowMinutes;
                    final h = diff ~/ 60;
                    final m = diff % 60;
                    countdownText = '${row.$1} in ${h}h ${m}m';
                    break;
                  }
                }

                for (final pinnedName in _pinnedPrayers.reversed) {
                  final idx = rows.indexWhere((r) => r.$1 == pinnedName);
                  if (idx != -1) {
                    final item = rows.removeAt(idx);
                    rows.insert(0, item);
                  }
                }

                final colorScheme = Theme.of(context).colorScheme;

                return RefreshIndicator(
                  onRefresh: () async {
                    _reload();
                    await _future;
                  },
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                        child: Text(
                          '${times.gregorianDate} · Malaysia method',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          countdownText,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                      for (final row in rows)
                        Dismissible(
                          key: ValueKey(row.$1),
                          direction: DismissDirection.startToEnd,
                          background: Container(
                            color: colorScheme.secondaryContainer,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 24),
                            child: Icon(
                              Icons.push_pin,
                              color: colorScheme.onSecondaryContainer,
                            ),
                          ),
                          confirmDismiss: (_) async {
                            _pinPrayer(row.$1);
                            return false;
                          },
                          child: row.$1 == nextPrayerName
                              ? Card(
                                  color: colorScheme.primaryContainer,
                                  child: ListTile(
                                    leading: Icon(row.$3),
                                    title: Row(
                                      children: [
                                        Text(
                                          row.$1,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        if (_pinnedPrayers.contains(row.$1))
                                          const Padding(
                                            padding: EdgeInsets.only(left: 6),
                                            child: Icon(
                                              Icons.push_pin,
                                              size: 16,
                                            ),
                                          ),
                                      ],
                                    ),
                                    trailing: Text(
                                      row.$2,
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
                                  leading: Icon(row.$3),
                                  title: Row(
                                    children: [
                                      Text(row.$1),
                                      if (_pinnedPrayers.contains(row.$1))
                                        const Padding(
                                          padding: EdgeInsets.only(left: 6),
                                          child: Icon(Icons.push_pin, size: 16),
                                        ),
                                    ],
                                  ),
                                  trailing: Text(
                                    row.$2,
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
