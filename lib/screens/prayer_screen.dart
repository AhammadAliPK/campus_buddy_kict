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
  late Future<PrayerTimes> _future;
  String _selectedCity = 'Kuala Lumpur';

  @override
  void initState() {
    super.initState();
    _future = _service.fetchKlTimes(_selectedCity);
    _loadSavedCity();
  }

  void _reload() => setState(() {
    _future = _service.fetchKlTimes(_selectedCity);
  });

  Future<void> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();

    final savedCity = prefs.getString('selectedCity');

    if (savedCity != null && mounted) {
      setState(() {
        _selectedCity = savedCity;
        _future = _service.fetchKlTimes(_selectedCity);
      });
    }
  }

  int _getNextPrayerIndex(List<(String, String, IconData)> rows) {
    final now = DateTime.now();

    for (int i = 0; i < rows.length; i++) {
      final time = rows[i].$2;
      final parts = time.split(':');

      final h = int.parse(parts[0]);
      final m = int.parse(parts[1]);

      final prayerTime = DateTime(now.year, now.month, now.day, h, m);

      if (prayerTime.isAfter(now)) {
        return i;
      }
    }

    return -1;
  }

  String _getCountdown(List<(String, String, IconData)> rows) {
    final now = DateTime.now();

    for (final row in rows) {
      final parts = row.$2.split(':');

      final h = int.parse(parts[0]);
      final m = int.parse(parts[1]);

      final prayerTime = DateTime(now.year, now.month, now.day, h, m);

      if (prayerTime.isAfter(now)) {
        final difference = prayerTime.difference(now);

        final hours = difference.inHours;
        final minutes = difference.inMinutes % 60;

        return '${row.$1} in ${hours}h ${minutes}m';
      }
    }

    return 'No more prayers today';
  }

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
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Sunset', times.sunset, Icons.wb_sunny_outlined),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          final nextPrayerIndex = _getNextPrayerIndex(rows);

          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${times.gregorianDate} · Today in $_selectedCity',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(12),
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedCity,
                    decoration: const InputDecoration(
                      labelText: 'Select city',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Kuala Lumpur',
                        child: Text('Kuala Lumpur'),
                      ),
                      DropdownMenuItem(
                        value: 'Kuantan',
                        child: Text('Kuantan'),
                      ),
                      DropdownMenuItem(
                        value: 'Johor Bahru',
                        child: Text('Johor Bahru'),
                      ),
                    ],
                    onChanged: (city) async {
                      if (city == null) return;

                      setState(() {
                        _selectedCity = city;
                        _future = _service.fetchKlTimes(_selectedCity);
                      });

                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('selectedCity', city);
                    },
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Text(
                    _getCountdown(rows),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),

                for (int i = 0; i < rows.length; i++)
                  Card(
                    color: i == nextPrayerIndex
                        ? Theme.of(context).colorScheme.primaryContainer
                        : null,
                    child: ListTile(
                      leading: Icon(rows[i].$3),
                      title: Text(rows[i].$1),
                      trailing: Text(
                        rows[i].$2,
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
    );
  }
}
