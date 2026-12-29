
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();

  // Available cities
  final List<String> _cities = [
    'Kuala Lumpur',
    'Kuantan',
    'Johor Bahru',
  ];

  // Currently selected city
  String _selectedCity = 'Kuala Lumpur';

  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadSavedCity();
  }

  // Load saved city when the screen opens
  Future<PrayerTimes> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();

    final savedCity = prefs.getString('selectedCity');

    if (savedCity != null && _cities.contains(savedCity)) {
      _selectedCity = savedCity;
    }

    return _service.fetchPrayerTimes(_selectedCity);
  }

  // Reload prayer times
  void _reload() {
    setState(() {
      _future = _service.fetchPrayerTimes(_selectedCity);
    });
  }

  Future<void> _changeCity(String city) async {
    setState(() {
      _selectedCity = city;
      _future = _service.fetchPrayerTimes(_selectedCity);
    });

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('selectedCity', city);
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

          // City dropdown
          Padding(
            padding: const EdgeInsets.all(16),
            child: DropdownButtonFormField<String>(
              value: _selectedCity,
              decoration: const InputDecoration(
                labelText: 'Select your city',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.location_city),
              ),
              items: _cities.map((city) {
                return DropdownMenuItem(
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

          // Prayer times data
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

                // Successful data
                final times = snapshot.data!;

                final rows = [
                  ('Imsak', times.imsak, Icons.nights_stay),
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

                final prayerIndexes = [1, 4, 6, 7];

                final nextIndex = prayerIndexes.firstWhere(
                  (i) {
                    final parts = rows[i].$2.split(':');
                    final h = int.tryParse(parts[0]);
                    final m = int.tryParse(parts[1]);

                    if (h == null || m == null) return false;

                    return h > now.hour ||
                        (h == now.hour && m > now.minute);
                  },
                  orElse: () => -1,
                );

                return RefreshIndicator( // <- UPDATE — replaces Column
                  onRefresh: () async {
                    _reload(); // fetch again — same as the ■ button
                    await _future; // spinner stays until data/error is back
                  },
                  child: ListView( // <- UPDATE — header moves INSIDE
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          '${times.gregorianDate} · Malaysia method',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      for (final (name, time, icon) in rows) // your Week-8 rows — unchanged
                        ListTile(
                          leading: Icon(icon),
                          title: Text(name),
                          trailing: Text(time,
                            style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                ); // <- UPDATE
              },
            ),
          ),
        ],
      ),
    );
  }
}