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

  String _city = 'Kuala Lumpur';

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(_city);
  }

  void _reload() => setState(() {
    _future = _service.fetchTimes(_city);
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: DropdownButton<String>(
              value: _city,
              isExpanded: true,
              items: const [
                DropdownMenuItem(
                  value: 'Kuala Lumpur',
                  child: Text('Kuala Lumpur'),
                ),
                DropdownMenuItem(value: 'Kuantan', child: Text('Kuantan')),
                DropdownMenuItem(
                  value: 'Johor Bahru',
                  child: Text('Johor Bahru'),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _city = value;
                  _future = _service.fetchTimes(_city);
                });
              },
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
                  ('Imsak', times.imsak, Icons.nightlight),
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

                String? nextPrayer;

                for (final (name, time, _) in rows) {
                  final parts = time.split(':');

                  if (parts.length != 2) continue;

                  final h = int.tryParse(parts[0]);
                  final m = int.tryParse(parts[1]);

                  if (h == null || m == null) continue;

                  if (h * 60 + m > nowMinutes) {
                    nextPrayer = name;
                    break;
                  }
                }

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        '${times.gregorianDate} · Malaysia method',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        children: [
                          for (final (name, time, icon) in rows)
                            if (name == nextPrayer)
                              Card(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                                child: ListTile(
                                  leading: Icon(icon),
                                  title: Text(name),
                                  trailing: Text(
                                    time,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              )
                            else
                              ListTile(
                                leading: Icon(icon),
                                title: Text(name),
                                trailing: Text(
                                  time,
                                  style: Theme.of(context).textTheme.titleLarge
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
