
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

  @override
  void initState() {
    super.initState();
    _future = _service.fetchKlTimes();
  }

  void _reload() => setState(() {
        _future = _service.fetchKlTimes();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times · KL'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
        ],
      ),
      body: FutureBuilder<PrayerTimes>(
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
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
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
            if (name == 'Sunrise') continue;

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

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '${times.gregorianDate} · Malaysia method',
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

              // Prayer times list
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                  ),
                  children: [
                    for (final (name, time, icon) in rows)
                      Card(
                        color: name == nextPrayer
                            ? Theme.of(context)
                                .colorScheme
                                .primaryContainer
                            : null,
                        child: ListTile(
                          leading: Icon(icon),
                          title: Text(name),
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
