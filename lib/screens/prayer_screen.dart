import 'dart:async';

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

  static const List<String> _cities = ['Kuala Lumpur', 'Kuantan', 'Gombak'];

  String _selectedCity = 'Kuala Lumpur';

  late Future<PrayerTimes> _future;

  DateTime _now = DateTime.now();

  Timer? _clockTimer;

  final List<String> _pinnedPrayers = [];

  @override
  void initState() {
    super.initState();

    _future = _loadInitialTimes();

    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });
  }

  Future<PrayerTimes> _loadInitialTimes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCity = prefs.getString('prayer_city');

      if (savedCity != null && _cities.contains(savedCity)) {
        _selectedCity = savedCity;
      }
    } catch (e) {
      debugPrint('Could not load city: $e');
    }

    return _service.fetchTimes(city: _selectedCity);
  }

  Future<void> _saveCity(String city) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('prayer_city', city);
    } catch (e) {
      debugPrint('Could not save city: $e');
    }
  }

  void _changeCity(String? city) {
    if (city == null || city == _selectedCity) return;

    setState(() {
      _selectedCity = city;
      _future = _service.fetchTimes(city: city);
    });

    _saveCity(city);
  }

  // Refresh button in the app bar.
  // The future is retained so FutureBuilder can track the request.
  Future<void> _reload() async {
    final future = _service.fetchTimes(city: _selectedCity);

    setState(() {
      _future = future;
      _now = DateTime.now();
    });

    try {
      await future;
    } catch (e) {
      debugPrint('Prayer refresh failed: $e');
    }
  }

  // Convert HH:MM into minutes after midnight.
  int? _minutesFromTime(String time) {
    final parts = time.split(':');

    if (parts.length < 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return null;
    }

    return hour * 60 + minute;
  }

  String _countdown(String time) {
    final minutes = _minutesFromTime(time);

    if (minutes == null) return '—';

    final target = DateTime(
      _now.year,
      _now.month,
      _now.day,
      minutes ~/ 60,
      minutes % 60,
    );

    final difference = target.difference(_now);

    return '${difference.inHours}h '
        '${difference.inMinutes % 60}m';
  }

  // Pin a prayer to the top.
  void _pinPrayer(String name) {
    setState(() {
      _pinnedPrayers.remove(name);
      _pinnedPrayers.insert(0, name);
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer Times'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _reload,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.location_city),
                const SizedBox(width: 12),
                const Text('City:'),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _selectedCity,
                    items: _cities.map((city) {
                      return DropdownMenuItem(value: city, child: Text(city));
                    }).toList(),
                    onChanged: _changeCity,
                  ),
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
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.wifi_off, size: 56),
                          const SizedBox(height: 12),
                          const Text(
                            'Unable to load prayer times',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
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

                if (!snapshot.hasData) {
                  return const Center(child: Text('No prayer data available.'));
                }

                final times = snapshot.data!;

                final rows = [
                  ('Fajr', times.fajr, Icons.nightlight),
                  ('Sunrise', times.sunrise, Icons.wb_sunny),
                  ('Dhuhr', times.dhuhr, Icons.wb_sunny),
                  ('Asr', times.asr, Icons.wb_cloudy),
                  ('Maghrib', times.maghrib, Icons.brightness_3),
                  ('Isha', times.isha, Icons.dark_mode),
                ];

                final currentMinutes = _now.hour * 60 + _now.minute;

                final nextIndex = rows.indexWhere((row) {
                  final prayerMinutes = _minutesFromTime(row.$2);

                  return prayerMinutes != null &&
                      prayerMinutes > currentMinutes;
                });

                final nextPrayer = nextIndex >= 0 ? rows[nextIndex] : null;

                // Pinned rows are shown before the remaining rows.
                final displayRows = [
                  for (final name in _pinnedPrayers)
                    for (final row in rows)
                      if (row.$1 == name) row,
                  for (final row in rows)
                    if (!_pinnedPrayers.contains(row.$1)) row,
                ];

                return RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(12),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          '${times.gregorianDate} · Malaysia method',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),

                      Row(
                        children: [
                          Expanded(
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  children: [
                                    const Text('Imsak'),
                                    const SizedBox(height: 6),
                                    Text(
                                      times.imsak,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  children: [
                                    const Text('Sunset'),
                                    const SizedBox(height: 6),
                                    Text(
                                      times.sunset,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (nextPrayer != null)
                        Card(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          child: ListTile(
                            leading: const Icon(Icons.access_time),
                            title: Text('${nextPrayer.$1} is next'),
                            subtitle: Text(
                              'Starts in ${_countdown(nextPrayer.$2)}',
                            ),
                            trailing: Text(
                              nextPrayer.$2,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ),

                      // Week 9: Swipe right to pin a prayer.
                      for (int index = 0; index < displayRows.length; index++)
                        Dismissible(
                          key: ValueKey(
                            'prayer-${displayRows[index].$1}-'
                            '${_pinnedPrayers.contains(displayRows[index].$1) ? 'pinned' : 'normal'}',
                          ),

                          direction:
                              _pinnedPrayers.contains(displayRows[index].$1)
                              ? DismissDirection.none
                              : DismissDirection.startToEnd,
                          background: Container(
                            color: Colors.teal,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 24),
                            child: const Icon(
                              Icons.push_pin,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (_) {
                            final name = displayRows[index].$1;
                            _pinPrayer(name);

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('$name pinned to top')),
                            );
                          },
                          child: Card(
                            color:
                                rows.indexWhere(
                                      (row) => row.$1 == displayRows[index].$1,
                                    ) ==
                                    nextIndex
                                ? Theme.of(context).colorScheme.primaryContainer
                                : null,
                            child: ListTile(
                              leading: Icon(displayRows[index].$3),
                              title: Text(displayRows[index].$1),
                              trailing: Text(
                                displayRows[index].$2,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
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
  }
}
