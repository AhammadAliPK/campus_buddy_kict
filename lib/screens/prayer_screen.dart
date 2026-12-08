import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'Kota Bharu'];

  final _service = PrayerService();
  String _city = _cities.first;
  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(_city); // in a FIELD, not inside build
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: DropdownButton<String>(
              isExpanded: true,
              value: _city,
              items: [
                for (final c in _cities)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (value) {
                if (value == null || value == _city) return;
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
                        Text('Could not load times\n${snapshot.error}',
                            textAlign: TextAlign.center),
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
                  ('Imsak', times.imsak, Icons.nights_stay),
                  ('Fajr', times.fajr, Icons.nightlight),
                  ('Sunrise', times.sunrise, Icons.wb_sunny),
                  ('Dhuhr', times.dhuhr, Icons.wb_sunny),
                  ('Asr', times.asr, Icons.wb_cloudy),
                  ('Sunset', times.sunset, Icons.wb_twilight),
                  ('Maghrib', times.maghrib, Icons.brightness_3),
                  ('Isha', times.isha, Icons.dark_mode),
                ];

                // find the first row that is still ahead of "now"
                final now = DateTime.now();
                final nowMinutes = now.hour * 60 + now.minute;
                final nextIndex = rows.indexWhere((r) {
                  final parts = r.$2.split(':');
                  if (parts.length != 2) return false;
                  final h = int.tryParse(parts[0]);
                  final m = int.tryParse(parts[1]);
                  return h != null && m != null && h * 60 + m > nowMinutes;
                });
                final nextName = nextIndex == -1 ? null : rows[nextIndex].$1;

                // Week 9: RefreshIndicator + header moved inside the ListView
                return RefreshIndicator(
                  onRefresh: () async {
                    _reload(); // fetch again — same as the refresh button
                    try {
                      await _future; // spinner stays until data/error is back
                    } catch (e) {
                      debugPrint('Refresh failed: $e');
                    }
                  },
                  child: ListView(
                    // lets you pull down even when the list fits on screen
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          '${times.gregorianDate} · Malaysia method',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      for (final (name, time, icon) in rows)
                        Card(
                          elevation: name == nextName ? 1 : 0,
                          color: name == nextName
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Colors.transparent,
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