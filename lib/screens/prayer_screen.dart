import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/prayer_services.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';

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
    _future = _service.fetchK1Times();
  }

  void _reload() => setState(() {
        _future = _service.fetchK1Times();
      });


  int? _toMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }



  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PrayerTimes>(
      future: _future,
      builder: (context, snapshot) {
        final now = DateTime.now();
        final nowMinutes = now.hour * 60 + now.minute;

        String? nextName;
        int? diffMinutes;
        List<(String, String, IconData)> rows = [];

        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.hasData) {
          final times = snapshot.data!;
          rows = [
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          // Step 7 & 8: Find the first prayer still ahead of "now"
          for (final (name, time, _) in rows) {
            final pMinutes = _toMinutes(time);
            if (pMinutes != null && pMinutes > nowMinutes) {
              nextName = name;
              diffMinutes = pMinutes - nowMinutes;
              break;
            }
          }
        }

        // Step 8: Format "Asr in 2h 15m"
        String? countdownText;
        if (nextName != null && diffMinutes != null) {
          final h = diffMinutes ~/ 60;
          final m = diffMinutes % 60;
          countdownText = '$nextName in ${h}h ${m}m';
        }

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Prayer Times , KL'),
                if (countdownText != null)
                  Text(
                    countdownText,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _reload,
              ),
            ],
          ),
          body: () {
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
                      'Could not load time\n${snapshot.error}',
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
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${times.gregorianDate}, Malaysia method',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final (name, time, icon) in rows)
                        if (name == nextName)
                          Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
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
          }(),
        );
      },
    );
  }
}