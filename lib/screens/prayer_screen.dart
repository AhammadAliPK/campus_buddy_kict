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
  Future<PrayerTimes>? _future;
  Timer? _timer;

  final List<String> _cities = ['Kuala Lumpur', 'Kuantan', 'Putrajaya'];

  String _selectedCity = 'Kuala Lumpur';

  @override
  void initState() {
    super.initState();

    // Retrieve previously selected city
    _loadSavedCity();

    // Update countdown every minute
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {});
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

      _future = _service.fetchTimes(_selectedCity);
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
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = _service.fetchTimes(_selectedCity);
    });
  }

  void _changeCity(String? city) {
    if (city == null || city == _selectedCity) return;

    setState(() {
      _selectedCity = city;
      _future = _service.fetchTimes(_selectedCity);
    });

    _saveCity(city);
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
                      final now = DateTime.now();
                      final nextPrayer = _nextPrayer(times, now);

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

                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              _selectedCity,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),

                          Text(
                            '${times.gregorianDate} · AlAdhan API',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),

                          if (nextPrayer == null)
                            const Padding(
                              padding: EdgeInsets.all(12),
                              child: Text(
                                'No more prayers scheduled for today.',
                              ),
                            ),

                          Expanded(
                            child: ListView(
                              padding: const EdgeInsets.all(8),
                              children: [
                                for (final (name, time, icon) in rows)
                                  Card(
                                    elevation: 0,
                                    color: name == nextPrayer
                                        ? Theme.of(context)
                                              .colorScheme
                                              .primaryContainer
                                        : Colors.transparent,
                                    child: ListTile(
                                      leading: Icon(icon),
                                      title: Text(name),
                                      subtitle: name == nextPrayer
                                          ? Text(
                                              'Next prayer · ${_countdown(time, now)}',
                                            )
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
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
