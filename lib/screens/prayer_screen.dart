import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';   // ← NEW: Week 10 chime
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  late Future<PrayerTimes> _future;
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];
  String _city = 'Kuala Lumpur';
  final _player = AudioPlayer();
  bool _fajrOn = false;                    // ← NEW: Week 10 HW1         
  String? _pinned;                         // ← NEW: Week 9 homework pin

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(_city);    // in a FIELD — see tip below
  }

   void _reload() => setState(() {
        _future = _service.fetchTimes(_city);
        // chime only once the new times have actually arrived
        _future.then((_) => _player.play(AssetSource('sounds/bell.mp3')),
            onError: (_) {});
      });

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
  Future<void> _toggleFajr() async {
    if (_fajrOn) {
      await ReminderService.cancel(1);
    } else {
      final times = await _future;
      final h = int.parse(times.fajr.split(':')[0]);
      final m = int.parse(times.fajr.split(':')[1]);
      final now = DateTime.now();
      var when = DateTime(now.year, now.month, now.day, h, m);
      if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
      await ReminderService.scheduleDaily(1, 'Fajr', 'Fajr at ${times.fajr}', when);
    }
    setState(() => _fajrOn = !_fajrOn);
  }

  void _pickCity(String? city) {
    if (city == null) return;
    _city = city;
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times'),
        actions: [
          IconButton(                                   // ← NEW: Week 10 HW1
            icon: Icon(_fajrOn ? Icons.alarm_on : Icons.alarm_off),
            tooltip: 'Daily Fajr reminder',
            onPressed: _toggleFajr,
          ),
          DropdownButton<String>(
            value: _city,
            items: _cities
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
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
          final rows = [
            ('Imsak', times.imsak, Icons.bedtime),
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Sunset', times.sunset, Icons.wb_twilight),
            ('Isha', times.isha, Icons.dark_mode),
          ];
          final now = DateTime.now();
          final nowMins = now.hour * 60 + now.minute;
          String? nextName;
          int nextMins = 0;
          for (final (name, time, _) in rows) {
            if (!time.contains(':')) continue;
            final h = int.parse(time.split(':')[0]);
            final m = int.parse(time.split(':')[1]);
            if (h * 60 + m > nowMins) {
              nextName = name;
              nextMins = h * 60 + m;
              break;
            }
          }
          final shownRows = [...rows];                      // ← NEW: Week 9 homework pin
          final p = shownRows.indexWhere((r) => r.$1 == _pinned);
          if (p > 0) shownRows.insert(0, shownRows.removeAt(p));
          return RefreshIndicator(                                // ← CHANGED: Week 9 pull to refresh
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text('${times.gregorianDate} · Malaysia method',
                          style: Theme.of(context).textTheme.titleMedium),
                      Text(nextName == null
                          ? 'All prayers done for today'
                          : '$nextName in ${(nextMins - nowMins) ~/ 60}h '
                            '${(nextMins - nowMins) % 60}m'),
                    ],
                  ),
                ),
                for (final (name, time, icon) in shownRows)
                  Dismissible(                                  // ← NEW: Week 9 homework pin
                    key: ValueKey(name),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      color: Colors.teal,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 24),
                      child: const Icon(Icons.push_pin, color: Colors.white),
                    ),
                    confirmDismiss: (_) async {
                      setState(() => _pinned = name);
                      return false;   // don't remove the row, just move it
                    },
                    child:
                  Card(
                    color: name == nextName
                        ? Theme.of(context).colorScheme.primaryContainer
                        : null,
                    child: ListTile(
                      leading: Icon(icon),
                      title: Text(name),
                      trailing: Text(time,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold)),
                    ),
                  )
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
