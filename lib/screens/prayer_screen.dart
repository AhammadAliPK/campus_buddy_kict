import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];

  final _service = PrayerService();
  String _selectedCity = _cities.first;
  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(_selectedCity);
  }

  void _reload() => setState(() {
    _future = _service.fetchTimes(_selectedCity);
  });

  void _onCityChanged(String? city) {
    if (city == null || city == _selectedCity) return;
    setState(() {
      _selectedCity = city;
      _future = _service.fetchTimes(_selectedCity);
    });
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

                int nextIndex = -1;
                String countdownText = 'All prayers completed for today';

                for (int i = 0; i < rows.length; i++) {
                  final prayerMinutes = _toMinutes(rows[i].$2);
                  if (prayerMinutes > nowMinutes) {
                    nextIndex = i;
                    final diff = prayerMinutes - nowMinutes;
                    final h = diff ~/ 60;
                    final m = diff % 60;
                    countdownText = '${rows[i].$1} in ${h}h ${m}m';
                    break;
                  }
                }

                final colorScheme = Theme.of(context).colorScheme;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                      child: Text(
                        '${times.gregorianDate} · Malaysia method',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        countdownText,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        children: [
                          for (int i = 0; i < rows.length; i++)
                            if (i == nextIndex)
                              Card(
                                color: colorScheme.primaryContainer,
                                child: ListTile(
                                  leading: Icon(rows[i].$3),
                                  title: Text(
                                    rows[i].$1,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  trailing: Text(
                                    rows[i].$2,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              )
                            else
                              ListTile(
                                leading: Icon(rows[i].$3),
                                title: Text(rows[i].$1),
                                trailing: Text(
                                  rows[i].$2,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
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