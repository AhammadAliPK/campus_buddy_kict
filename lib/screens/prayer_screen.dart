import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_services.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];

  final _service = PrayerService();
  final _prefs = SharedPreferencesAsync();
  String _city = 'Kuala Lumpur'; // screen remembers the choice
  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadSavedCity();
  }

  // Read the saved city first, then fetch its times.
  Future<PrayerTimes> _loadSavedCity() async {
    final saved = await _prefs.getString('city');
    if (saved != null && _cities.contains(saved) && mounted) {
      setState(() => _city = saved);
    }
    return _service.fetchTimes(_city);
  }

  void _reload() => setState(() {
    _future = _service.fetchTimes(_city);
  });

  void _changeCity(String? city) {
    if (city == null) return;
    _city = city;
    _prefs.setString('city', city); // saved for next restart
    _reload();
  }

  int? _minutesUntil(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    final now = DateTime.now();
    return (h * 60 + m) - (now.hour * 60 + now.minute);
  }

  // Imsak, Sunrise and Sunset are not prayers, so they are skipped.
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
                const Text('Prayer times'),
                if (next != null)
                  Text(
                    '${next.$1} in ${next.$2 ~/ 60}h ${next.$2 % 60}m',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
            actions: [
              DropdownButton<String>(
                value: _city,
                items: [
                  for (final c in _cities)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: _changeCity,
              ),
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

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            '${times.gregorianDate} · $_city',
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
