import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  static const _cityKey = 'selected_prayer_city';
  static const _cities = [
    'Kuala Lumpur',
    'Kuantan',
    'Seremban',
    'Johor Bahru',
    'George Town',
  ];

  final _service = PrayerService();
  final _player = AudioPlayer();
  final _prefs = SharedPreferencesAsync();
  String _selectedCity = _cities.first;
  late Future<PrayerTimes> _future;

  // tracks pinned prayer and display order
  String? _pinnedPrayer;
  final List<String> _rowOrder = [
    'Imsak',
    'Fajr',
    'Sunrise',
    'Dhuhr',
    'Asr',
    'Sunset',
    'Maghrib',
    'Isha',
  ];

  @override
  void initState() {
    super.initState();
    _future = _loadSavedCityAndFetch(); // in a FIELD — see tip below
  }

  Future<PrayerTimes> _loadSavedCityAndFetch() async {
    final savedCity = await _prefs.getString(_cityKey);
    if (savedCity != null && _cities.contains(savedCity)) {
      _selectedCity = savedCity;
      if (mounted) setState(() {});
    }
    return _service.fetchTimes(_selectedCity);
  }

  void _reload() {
    setState(() {
    _future = _service.fetchTimes(_selectedCity);
    });
    _future.then(
    (_) => _player.play(AssetSource('sounds/bell.mp3')),
    onError: (_) {},
    );
  }

  Future<void> _onCityChanged(String? newCity) async {
    if (newCity == null || newCity == _selectedCity) return;
    setState(() {
      _selectedCity = newCity;
      _future = _service.fetchTimes(_selectedCity);
    });
    await _prefs.setString(_cityKey, newCity);
  }

  // move swiped prayer to index 0
  void _pinPrayer(String name) {
    setState(() {
      _rowOrder.remove(name);
      _rowOrder.insert(0, name);
      _pinnedPrayer = name;
    });
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text('$name pinned to top')));
  }

  int? _toMinutes(String time) {
    final parts = time.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  static const _fajrNotifId = 100;
  bool _fajrReminderOn = false;

  DateTime? _nextFajrOccurrence(String fajrTime) {
    final parts = fajrTime.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;

    final now = DateTime.now();
    var when = DateTime(now.year, now.month, now.day, h, m);
    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 1));
    }
    return when;
  }

  Future<void> _toggleFajrReminder(String fajrTime) async {
    if (_fajrReminderOn) {
      await ReminderService.cancel(_fajrNotifId);
      setState(() => _fajrReminderOn = false);
      return;
    }

    final when = _nextFajrOccurrence(fajrTime);
    if (when == null) return;

    await ReminderService.schedule(
      _fajrNotifId,
      'Daily Prayer Reminder',
      'Fajr at $fajrTime',
      when,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    setState(() => _fajrReminderOn = true);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PrayerTimes>(
      future: _future,
      builder: (context, snapshot) {
        String? nextName;
        String? nextCountdown;
        List<(String, String, IconData)> rows = [];

        // Compute next prayer + countdown once data is ready
        if (snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError &&
            snapshot.hasData) {
          final times = snapshot.data!;
          rows = [
            ('Imsak', times.imsak, Icons.bedtime_outlined),
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Sunset', times.sunset, Icons.wb_twilight),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          final now = DateTime.now();
          final nowMins = now.hour * 60 + now.minute;

          for (final (name, time, _) in rows) {
            final prayerMins = _toMinutes(time);
            if (prayerMins != null && prayerMins > nowMins) {
              final diff = prayerMins - nowMins;
              nextName = name;
              nextCountdown = '$name in ${diff ~/ 60}h ${diff % 60}m';
              break;
            }
          }

          // Fallback after Isha so tomorrow's Fajr is still highlighted
          if (nextName == null) {
            final fajrMins = _toMinutes(times.fajr);
            if (fajrMins != null) {
              final diff = (24 * 60 - nowMins) + fajrMins;
              nextName = 'Fajr';
              nextCountdown = 'Fajr in ${diff ~/ 60}h ${diff % 60}m';
            }
          }
        }

        // Reorder rows for display without affecting chronological next-prayer math
        final orderedRows = [
          for (final key in _rowOrder) ...rows.where((row) => row.$1 == key),
        ];

        final fajrTime = snapshot.data?.fajr;

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Prayer times · $_selectedCity'),
                if (nextCountdown != null)
                  Text(
                    nextCountdown,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Daily Fajr reminder',
                icon: Icon(
                  _fajrReminderOn
                      ? Icons.notifications_active
                      : Icons.notifications_none,
                ),
                onPressed: fajrTime == null
                    ? null
                    : () => _toggleFajrReminder(fajrTime),
              ),
              IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('City'),
                    DropdownButton<String>(
                      value: _selectedCity,
                      items: _cities
                          .map(
                            (city) => DropdownMenuItem(
                              value: city,
                              child: Text(city),
                            ),
                          )
                          .toList(),
                      onChanged: _onCityChanged,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: Builder(
                  builder: (context) {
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
                    return RefreshIndicator(
                      onRefresh: () async {
                        _reload(); // fetch again — same as the ■ button
                        await _future; // spinner stays until data/error is back
                      },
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
                          for (final (name, time, icon) in orderedRows)
                            Dismissible(
                              key: ValueKey(name),
                              direction: DismissDirection.startToEnd,
                              background: Container(
                                color: Colors.teal.shade400,
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.only(left: 24),
                                child: const Row(
                                  children: [
                                    Icon(Icons.push_pin, color: Colors.white),
                                    SizedBox(width: 8),
                                    Text(
                                      'Pin',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              confirmDismiss: (_) async {
                                _pinPrayer(name);
                                return false; // keep row in list; it moves to index 0
                              },
                              child: name == nextName
                                  ? Card(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primaryContainer,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 4,
                                      ),
                                      child: ListTile(
                                        leading: Icon(icon),
                                        title: Row(
                                          children: [
                                            Text(name),
                                            if (name == _pinnedPrayer) ...[
                                              const SizedBox(width: 6),
                                              const Icon(
                                                Icons.push_pin,
                                                size: 16,
                                              ),
                                            ],
                                          ],
                                        ),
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
                                      title: Row(
                                        children: [
                                          Text(name),
                                          if (name == _pinnedPrayer) ...[
                                            const SizedBox(width: 6),
                                            const Icon(
                                              Icons.push_pin,
                                              size: 16,
                                            ),
                                          ],
                                        ],
                                      ),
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
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}