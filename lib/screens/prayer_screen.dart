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

  String _selectedCity = 'Kuala Lumpur';

  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _loadSavedCity();
  }

  Future<void> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();

    final savedCity = prefs.getString('selectedCity');

    if (savedCity != null) {
      _selectedCity = savedCity;
    }

    setState(() {
      _future = _service.fetchTimes(_selectedCity);
    });
  }

  void _reload() => setState(() {
    _future = _service.fetchTimes(_selectedCity);
  });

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

          final rows = [
            ('Imsak', times.imsak, Icons.nightlight),
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Sunset', times.sunset, Icons.wb_sunny),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          final now = DateTime.now();

          // Find the next upcoming prayer
          final nextPrayerIndex = rows.indexWhere((row) {
            final parts = row.$2.split(':');
            final hour = int.parse(parts[0]);
            final minute = int.parse(parts[1]);

            final prayerTime = DateTime(
              now.year,
              now.month,
              now.day,
              hour,
              minute,
            );

            return prayerTime.isAfter(now);
          });

          // Calculate time remaining until the next prayer
          String? timeUntilNextPrayer;

          if (nextPrayerIndex != -1) {
            final nextTime = rows[nextPrayerIndex].$2;
            final parts = nextTime.split(':');

            final prayerDateTime = DateTime(
              now.year,
              now.month,
              now.day,
              int.parse(parts[0]),
              int.parse(parts[1]),
            );

            final difference = prayerDateTime.difference(now);

            final hours = difference.inHours;
            final minutes = difference.inMinutes % 60;

            timeUntilNextPrayer =
                '${rows[nextPrayerIndex].$1} in ${hours}h ${minutes}m';
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: DropdownButton<String>(
                  value: _selectedCity,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                      value: 'Kuala Lumpur',
                      child: Text('Kuala Lumpur'),
                    ),
                    DropdownMenuItem(
                      value: 'Shah Alam',
                      child: Text('Shah Alam'),
                    ),
                    DropdownMenuItem(
                      value: 'Putrajaya',
                      child: Text('Putrajaya'),
                    ),
                  ],

                  onChanged: (city) async {
                    if (city == null) return;

                    setState(() {
                      _selectedCity = city;
                      _future = _service.fetchTimes(_selectedCity);
                    });

                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString('selectedCity', city);
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '${times.gregorianDate} · Malaysia method',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),

              // Bonus: display countdown
              if (timeUntilNextPrayer != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Text(
                    timeUntilNextPrayer,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),

              Expanded(
                child: ListView(
                  children: [
                    for (var i = 0; i < rows.length; i++)
                      Card(
                        color: i == nextPrayerIndex
                            ? Theme.of(context).colorScheme.primaryContainer
                            : null,
                        child: ListTile(
                          leading: Icon(rows[i].$3),
                          title: Text(rows[i].$1),
                          trailing: Text(rows[i].$2),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
