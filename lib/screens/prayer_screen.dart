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
    static const _cities = ['Kuala Lumpur', 'Johor Bahru', 'Kota Kinabalu'];
    String _city = _cities.first;
    late Future<PrayerTimes> _future;

 @override
 void initState() {
    super.initState();
    _future = _loadSavedCityThenFetch(); // in a FIELD — see tip below
 }

 Future<PrayerTimes> _loadSavedCityThenFetch() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('city');
    if (saved != null && _cities.contains(saved) && mounted) {
      setState(() => _city = saved); // AppBar sits outside FutureBuilder, needs its own rebuild
    }
    return _service.fetchTimes(_city);
 }

 void _pickCity(String? city) {
    if (city == null || city == _city) return;
    setState(() {
      _city = city;
      _future = _service.fetchTimes(city);
    });
    SharedPreferences.getInstance().then((p) => p.setString('city', city));
 }

 void _reload() => setState(() {
    _future = _service.fetchTimes(_city);
 });

 // Minutes from now until 'HH:MM'; negative if already passed today.
 int _minsUntil(String time) {
    final parts = time.split(':');
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts.length > 1 ? parts[1] : '');
    if (h == null || m == null) return -1; // '—' fallback from the model
    final now = DateTime.now();
    return (h * 60 + m) - (now.hour * 60 + now.minute);
 }

 @override
 Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<PrayerTimes>(
          future: _future, // same future, no new request
          builder: (context, snapshot) {
            String? sub;
            if (snapshot.hasData) {
              final t = snapshot.data!;
              for (final (name, time) in [
                ('Fajr', t.fajr), ('Dhuhr', t.dhuhr), ('Asr', t.asr),
                ('Maghrib', t.maghrib), ('Isha', t.isha),
              ]) {
                final mins = _minsUntil(time);
                if (mins > 0) {
                  sub = '$name in ${mins ~/ 60}h ${mins % 60}m';
                  break;
                }
              }
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_city),
                if (sub != null)
                  Text(sub, style: Theme.of(context).textTheme.bodySmall),
              ],
            );
          },
        ),
        actions: [
        DropdownButton<String>(
          value: _city,
          underline: const SizedBox(),
          items: [
            for (final c in _cities) DropdownMenuItem(value: c, child: Text(c)),
          ],
          onChanged: _pickCity,
        ),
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
      final rows = [('Imsak', times.imsak, Icons.bedtime),
      ('Fajr', times.fajr, Icons.nightlight),
      ('Sunrise', times.sunrise, Icons.wb_sunny),
      ('Dhuhr', times.dhuhr, Icons.wb_sunny),
      ('Asr', times.asr, Icons.wb_cloudy),
      ('Sunset', times.sunset, Icons.wb_twilight),
      ('Maghrib', times.maghrib, Icons.brightness_3),
      ('Isha', times.isha, Icons.dark_mode),
      ];
      final next = rows.where((r) => _minsUntil(r.$2) > 0).firstOrNull;
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text('${times.gregorianDate} · Malaysia method',
              style: Theme.of(context).textTheme.titleMedium),
      ),
        Expanded(
          child: ListView(
            children: [
              for (final (name, time, icon) in rows)
                () {
                  final tile = ListTile(
                    leading: Icon(icon),
                    title: Text(name),
                    trailing: Text(time,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold)),
                  );
                  return name == next?.$1
                      ? Card(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          child: tile,
                        )
                      : tile;
                }(),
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