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

  @override
  void initState() {
    super.initState();

    _future = _loadInitialTimes();

    // Update countdown every minute.
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });
  }

  // Load the saved city before fetching prayer times.
  Future<PrayerTimes> _loadInitialTimes() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final savedCity = prefs.getString('prayer_city');

      if (savedCity != null && _cities.contains(savedCity)) {
        _selectedCity = savedCity;
      }
    } catch (e) {
      debugPrint('Could not load saved city: $e');
    }

    return _service.fetchTimes(city: _selectedCity);
  }

  // Save the selected city.
  Future<void> _saveCity(String city) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('prayer_city', city);
    } catch (e) {
      debugPrint('Could not save selected city: $e');
    }
  }

  // Change city and request its prayer times.
  void _changeCity(String? city) {
    if (city == null || city == _selectedCity) return;

    setState(() {
      _selectedCity = city;
      _future = _service.fetchTimes(city: city);
    });

    _saveCity(city);
  }

  // Refresh prayer times.
  void _reload() {
    setState(() {
      _now = DateTime.now();
      _future = _service.fetchTimes(city: _selectedCity);
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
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

    if (minutes == null) return '';

    final target = DateTime(
      _now.year,
      _now.month,
      _now.day,
      minutes ~/ 60,
      minutes % 60,
    );

    final difference = target.difference(_now);

    final hours = difference.inHours;
    final remainingMinutes = difference.inMinutes % 60;

    return '${hours}h ${remainingMinutes}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer Times'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh prayer times',
            onPressed: _reload,
          ),
        ],
      ),
      body: Column(
        children: [
          // City selector.
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.location_city),
                const SizedBox(width: 12),
                const Text(
                  'City:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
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
                // Loading state.
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Loading prayer times...'),
                      ],
                    ),
                  );
                }

                // Error state.
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.wifi_off, size: 64),
                          const SizedBox(height: 16),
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
                          const SizedBox(height: 20),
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

                return RefreshIndicator(
                  onRefresh: () async {
                    final future = _service.fetchTimes(city: _selectedCity);

                    setState(() {
                      _future = future;
                      _now = DateTime.now();
                    });

                    await future;
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(12),
                    children: [
                      Text(
                        '${times.gregorianDate} · Malaysia method',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),

                      const SizedBox(height: 16),

                      // Additional Assignment 6 timings.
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

                      const SizedBox(height: 12),

                      // Next prayer countdown.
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
                        )
                      else
                        const Card(
                          child: ListTile(
                            title: Text('No upcoming prayer today'),
                          ),
                        ),

                      const SizedBox(height: 8),

                      // Main prayer timings.
                      for (int index = 0; index < rows.length; index++)
                        Card(
                          color: index == nextIndex
                              ? Theme.of(context).colorScheme.primaryContainer
                              : null,
                          child: ListTile(
                            leading: Icon(rows[index].$3),
                            title: Text(rows[index].$1),
                            trailing: Text(
                              rows[index].$2,
                              style: Theme.of(context).textTheme.titleLarge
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
