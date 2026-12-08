import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_services.dart';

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

  // Minutes from now until 'HH:MM'. Negative means it has passed.
  int? _minutesUntil(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    final now = DateTime.now();
    return (h * 60 + m) - (now.hour * 60 + now.minute);
  }

  // Next prayer and minutes left. Sunrise is not a prayer, so skip it.
  (String, int)? _nextPrayer(PrayerTimes t) {
    final prayers = [
      ('Fajr', t.fajr),
      ('Dhuhr', t.dhuhr),
      ('Asr', t.asr),
      ('Maghrib', t.maghrib),
      ('Isha', t.isha),
    ];
    for (final (name, time) in prayers) {
      final diff = _minutesUntil(time);
      if (diff != null && diff > 0) return (name, diff);
    }
    // After Isha: tomorrow's Fajr (approximated with today's time).
    final fajr = _minutesUntil(t.fajr);
    return fajr == null ? null : ('Fajr', fajr + 24 * 60);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PrayerTimes>(
      future: _future,
      builder: (context, snapshot) {
        final done = snapshot.connectionState == ConnectionState.done;
        final next = done && snapshot.hasData && !snapshot.hasError
            ? _nextPrayer(snapshot.data!)
            : null;

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Prayer times · KL'),
                if (next != null)
                  Text(
                    '${next.$1} in ${next.$2 ~/ 60}h ${next.$2 % 60}m',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
            actions: [
              IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
            ],
          ),
          body: _buildBody(context, snapshot, next?.$1),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    AsyncSnapshot<PrayerTimes> snapshot,
    String? nextName,
  ) {
    // 1. Loading
    if (snapshot.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());
    }
    // 2. Error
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
    // 3. Data
    final times = snapshot.data!;
    final rows = [
      ('Fajr', times.fajr, Icons.nightlight),
      ('Sunrise', times.sunrise, Icons.wb_sunny),
      ('Dhuhr', times.dhuhr, Icons.wb_sunny),
      ('Asr', times.asr, Icons.wb_cloudy),
      ('Maghrib', times.maghrib, Icons.brightness_3),
      ('Isha', times.isha, Icons.dark_mode),
    ];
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
                Card(
                  elevation: 0,
                  color: name == nextName
                      ? Theme.of(context).colorScheme.primaryContainer
                      : Colors.transparent,
                  child: ListTile(
                    leading: Icon(icon),
                    title: Text(name),
                    trailing: Text(
                      time,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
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
  }
}
