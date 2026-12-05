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
    _future = _service.fetchKlTimes(); // in a FIELD — see tip below
  }

  void _reload() => setState(() {
    _future = _service.fetchKlTimes();
  });
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times · KL'),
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
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          final DateTime now = DateTime.now();
          var nextPrayer = '';
          for (final (name, time, _) in rows) {
            final prayerTime = DateTime(
              DateTime.now().year,
              DateTime.now().month,
              DateTime.now().day,
              int.parse(time.split(':')[0]), // hour
              int.parse(time.split(':')[1]), // minute
            );

            if (now.isBefore(prayerTime)) {
              final difference = prayerTime.difference(now).inMinutes;
              final differenceHour = (difference / 60).floor();
              final differenceMin = difference - (differenceHour * 60);
              nextPrayer = '$name:$differenceHour h $differenceMin min';
              break;
            }
            nextPrayer = 'Fajr:';
          }

          return RefreshIndicator(
            onRefresh: () async {
              _reload(); // fetch again — same as the n button
              await _future; // spinner stays until data/error is back
            },
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${nextPrayer.split(':')[0]} in ${nextPrayer.split(':')[1]}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${times.gregorianDate} · Malaysia method',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (final (name, time, icon) in rows)
                  ListTile(
                    leading: Icon(icon),
                    title: Text(name),
                    trailing: Text(
                      time,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    tileColor: name == nextPrayer.split(':')[0]? Colors.amber:Colors.white,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
