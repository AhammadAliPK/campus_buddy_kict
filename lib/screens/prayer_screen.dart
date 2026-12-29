import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  final _prefs = SharedPreferencesAsync();
  String _selectedCity = 'Kuala Lumpur';
  late Future<PrayerTimes> _future;

  @override
void initState() {
  super.initState();
  _future = _loadSavedCityAndTimes();
}

Future<PrayerTimes> _loadSavedCityAndTimes() async {
  final savedCity = await _prefs.getString('selected_city');

  if (savedCity != null &&
      ['Kuala Lumpur', 'Shah Alam', 'Kuantan'].contains(savedCity)) {
    _selectedCity = savedCity;
  }

  return _service.fetchTimes(_selectedCity);
}

  void _reload() => setState(() {
        _future = _service.fetchTimes(_selectedCity);
      });

Future<void> _changeCity(String city) async {
  setState(() {
    _selectedCity = city;
    _future = _service.fetchTimes(_selectedCity);
  });

  await _prefs.setString('selected_city', city);
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<PrayerTimes>(
  future: _future,
  builder: (context, snapshot) {
    if (!snapshot.hasData) {
      return Text('Prayer times · $_selectedCity');
    }

    final times = snapshot.data!;
    final now = DateTime.now();

    final prayers = [
      ('Fajr', times.fajr),
      ('Dhuhr', times.dhuhr),
      ('Asr', times.asr),
      ('Maghrib', times.maghrib),
      ('Isha', times.isha),
    ];

    for (final (name, time) in prayers) {
      final h = int.parse(time.split(':')[0]);
      final m = int.parse(time.split(':')[1]);

      final prayerTime = DateTime(
        now.year,
        now.month,
        now.day,
        h,
        m,
      );

      if (prayerTime.isAfter(now)) {
        final remaining = prayerTime.difference(now);
        final hours = remaining.inHours;
        final minutes = remaining.inMinutes % 60;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Prayer times · $_selectedCity'),
            Text(
              '$name in ${hours}h ${minutes}m',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        );
      }
    }

    return Text('Prayer times · $_selectedCity');
  },
),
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
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(),
            );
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
            ('Sunset', times.sunset, Icons.wb_sunny),
            ('Isha', times.isha, Icons.dark_mode),
            ];

          final now = DateTime.now();
String? nextPrayer;

for (final (name, time, _) in rows) {
  if (name == 'Imsak' || name == 'Sunrise' || name == 'Sunset') {
    continue;
  }
  final h = int.parse(time.split(':')[0]);
  final m = int.parse(time.split(':')[1]);

  if (nextPrayer == null &&
      (h > now.hour || (h == now.hour && m > now.minute))) {
    nextPrayer = name;
  }
}

return RefreshIndicator(
  onRefresh: () async {
    _reload();
    await _future;
  },
  child: ListView(
    children: [
      Padding(
        padding: const EdgeInsets.all(12),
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
              value: 'Kuantan',
              child: Text('Kuantan'),
            ),
          ],
          onChanged: (city) {
            if (city != null) {
              _changeCity(city);
            }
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

      for (final (name, time, icon) in rows)
        Card(
          color: name == nextPrayer
              ? Theme.of(context).colorScheme.primaryContainer
              : null,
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
    );
  }
}