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
  late Future<PrayerTimes> _future;

  String _selectedCity = 'Kuala Lumpur';
  String? _pinnedName;

  static const _cities = [
    'Kuala Lumpur',
    'Kuantan',
    'Johor Bahru',
    'George Town',
  ];

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(_selectedCity);
    _loadSavedCity();
  }

  Future<void> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('prayer_city');
    if (saved != null && _cities.contains(saved) && saved != _selectedCity) {
      setState(() {
        _selectedCity = saved;
        _future = _service.fetchTimes(_selectedCity);
      });
    }
  }

  Future<void> _changeCity(String? newCity) async {
    if (newCity == null || newCity == _selectedCity) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('prayer_city', newCity);
    setState(() {
      _selectedCity = newCity;
      _future = _service.fetchTimes(_selectedCity);
    });
  }

  void _reload() => setState(() {
        _future = _service.fetchTimes(_selectedCity);
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Prayer times · $_selectedCity'),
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
          final rows = <(String, String, IconData)>[
            ('Imsak', times.imsak, Icons.nights_stay_outlined),
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Sunset', times.sunset, Icons.wb_twilight),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          // Calculate next prayer before moving any pinned row to index 0
          final now = DateTime.now();
          final nowMinutes = now.hour * 60 + now.minute;

          String? nextPrayer;
          int? diffMinutes;

          for (final (name, time, _) in rows) {
            final parts = time.split(':');
            if (parts.length == 2) {
              final h = int.tryParse(parts[0]) ?? 0;
              final m = int.tryParse(parts[1]) ?? 0;
              final rowMinutes = h * 60 + m;

              if (rowMinutes > nowMinutes) {
                nextPrayer = name;
                diffMinutes = rowMinutes - nowMinutes;
                break;
              }
            }
          }

          // Move pinned prayer to the top of the list for today
          if (_pinnedName != null) {
            final pinnedIndex = rows.indexWhere((r) => r.$1 == _pinnedName);
            if (pinnedIndex != -1) {
              final pinnedRow = rows.removeAt(pinnedIndex);
              rows.insert(0, pinnedRow);
            }
          }

          final String statusLine;
          if (nextPrayer != null && diffMinutes != null) {
            final h = diffMinutes ~/ 60;
            final m = diffMinutes % 60;
            statusLine = '$nextPrayer in ${h}h ${m}m';
          } else {
            statusLine = 'All prayers for today have passed';
          }

          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Text(
                    statusLine,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${times.gregorianDate} · Malaysia',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      DropdownButton<String>(
                        value: _selectedCity,
                        items: _cities
                            .map((city) => DropdownMenuItem(
                                  value: city,
                                  child: Text(city),
                                ))
                            .toList(),
                        onChanged: _changeCity,
                      ),
                    ],
                  ),
                ),
                for (final (name, time, icon) in rows)
                  Dismissible(
                    key: ValueKey('${name}_${name == _pinnedName}'),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      color: Theme.of(context).colorScheme.primary,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 24),
                      child: const Icon(Icons.push_pin, color: Colors.white),
                    ),
                    onDismissed: (_) {
                      setState(() => _pinnedName = name);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('$name pinned to top')),
                      );
                    },
                    child: name == nextPrayer
                        ? Card(
                            color:
                                Theme.of(context).colorScheme.primaryContainer,
                            child: ListTile(
                              leading: Icon(icon),
                              title: Row(
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                  if (name == _pinnedName) ...[
                                    const SizedBox(width: 6),
                                    const Icon(Icons.push_pin, size: 16),
                                  ],
                                ],
                              ),
                              trailing: Text(
                                time,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                          )
                        : ListTile(
                            leading: Icon(icon),
                            title: Row(
                              children: [
                                Text(name),
                                if (name == _pinnedName) ...[
                                  const SizedBox(width: 6),
                                  const Icon(Icons.push_pin, size: 16),
                                ],
                              ],
                            ),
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