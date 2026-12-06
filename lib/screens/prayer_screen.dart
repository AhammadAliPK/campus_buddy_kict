import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  late Future<PrayerTimes> _future;

  final List<String> _cities = [
    'Kuala Lumpur',
    'Gombak',
    'Kuantan',
  ];

  String _selectedCity = 'Kuala Lumpur';

    // Week 9: Pinned prayer times
    final List<String> _pinnedPrayers = [];
    String? _pinnedDate;

    @override
    void initState() {
      super.initState();
      _future = _loadSavedCity();
    }


  Future<PrayerTimes> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();

    final savedCity = prefs.getString('selected_city');

    if (mounted &&
        savedCity != null &&
        _cities.contains(savedCity)) {
      setState(() {
        _selectedCity = savedCity;
      });
    }

    return _service.fetchTimes(_selectedCity);
  }

  Future<void> _saveCity(String city) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('selected_city', city);
  }


  void _reload() => setState(() {
    _future = _service.fetchTimes(_selectedCity);
  });

  // Convert HH:MM into total minutes
  int? _toMinutes(String time) {
    final parts = time.split(':');

    if (parts.length != 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || minute == null) return null;

    return hour * 60 + minute;
  }

    // Week 9: Pin a prayer to the top
    void _pinPrayer(String name, String date) {
      setState(() {
        if (_pinnedDate != date) {
          _pinnedPrayers.clear();
          _pinnedDate = date;
        }

        _pinnedPrayers.remove(name);
        _pinnedPrayers.insert(0, name);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$name pinned to the top'),
        ),
      );
    }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Prayer times · $_selectedCity'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
        ],
      ),
      
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: DropdownButtonFormField<String>(
              key: ValueKey(_selectedCity),
              initialValue: _selectedCity,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Select city',
                prefixIcon: Icon(Icons.location_city),
                border: OutlineInputBorder(),
              ),
              items: _cities.map((city) {
                return DropdownMenuItem<String>(
                  value: city,
                  child: Text(city),
                );
              }).toList(),
              onChanged: (city) async {
                if (city == null) return;

                setState(() {
                  _selectedCity = city;
                  _future = _service.fetchTimes(city);
                });

                await _saveCity(city);
              },
            ),
          ),

          Expanded(
            child: FutureBuilder<PrayerTimes>(

              future: _future,
              builder: (context, snapshot) {
                // Loading state
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

          // Error state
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

          // Success state
          final times = snapshot.data!;
          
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

          // Get current time
          final now = DateTime.now();
          final nowMinutes = now.hour * 60 + now.minute;

          // Find the next prayer
          String? nextPrayer;
          int remainingMinutes = 0;

          for (final (name, time, _) in rows) {
            // Sunrise is not an obligatory prayer
            if (name == 'Sunrise' ||
                name == 'Imsak' ||
                name == 'Sunset') {
              continue;
            }

            final prayerMinutes = _toMinutes(time);

            if (prayerMinutes != null &&
                prayerMinutes > nowMinutes) {
              nextPrayer = name;
              remainingMinutes = prayerMinutes - nowMinutes;
              break;
            }
          }

          // Calculate countdown
          final hours = remainingMinutes ~/ 60;
          final minutes = remainingMinutes % 60;

          // Week 9: Display pinned prayers first
          final displayRows = [...rows];

          if (_pinnedDate == times.gregorianDate) {
            for (final pinnedName in _pinnedPrayers.reversed) {
              final index = displayRows.indexWhere(
                (row) => row.$1 == pinnedName,
              );

              if (index != -1) {
                final pinnedRow = displayRows.removeAt(index);
                displayRows.insert(0, pinnedRow);
              }
            }
          }

          return RefreshIndicator(
            onRefresh: () async {
              _reload();

              try {
                await _future;
              } catch (_) {
                // FutureBuilder displays the error state.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                // Date header
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${times.gregorianDate} · Malaysia method',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),

                // Next prayer countdown
                Padding(
                  padding: const EdgeInsets.only(
                    bottom: 12,
                    left: 12,
                    right: 12,
                  ),
                  child: Text(
                    nextPrayer != null
                        ? '$nextPrayer in ${hours}h ${minutes}m'
                        : 'All prayers for today have passed',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .primary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),

                
            for (final (name, time, icon) in displayRows)
              Dismissible(
                key: ValueKey(name),

                // Swipe from left to right
                direction: DismissDirection.startToEnd,

                background: Container(
                  color: Colors.teal,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.only(left: 24),
                  child: const Icon(
                    Icons.push_pin,
                    color: Colors.white,
                  ),
                ),

                confirmDismiss: (_) async {
                  _pinPrayer(name, times.gregorianDate);

                  // Do not delete the prayer
                  return false;
                },

                child: Card(
                  color: name == nextPrayer
                      ? Theme.of(context)
                          .colorScheme
                          .primaryContainer
                      : null,

                  child: ListTile(
                    leading: Icon(icon),

                    title: Row(
                      children: [
                        Text(name),

                        if (_pinnedDate == times.gregorianDate &&
                            _pinnedPrayers.contains(name))
                          const Padding(
                            padding: EdgeInsets.only(left: 8),
                            child: Icon(
                              Icons.push_pin,
                              size: 16,
                              color: Colors.teal,
                            ),
                          ),
                      ],
                    ),

                    subtitle: name == nextPrayer
                        ? const Text('Next prayer')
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
