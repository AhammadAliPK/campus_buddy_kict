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
  static const _cityPrefKey = 'selected_prayer_city';
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];

  final _service = PrayerService();
  String _selectedCity = 'Kuala Lumpur';
  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(city: _selectedCity);
    _loadSavedCity();
  }

  Future<void> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_cityPrefKey);
    if (saved != null && _cities.contains(saved) && saved != _selectedCity) {
      setState(() {
        _selectedCity = saved;
        _future = _service.fetchTimes(city: _selectedCity);
      });
    }
  }

  Future<void> _onCityChanged(String? newCity) async {
    if (newCity == null) return;
    setState(() {
      _selectedCity = newCity;
      _future = _service.fetchTimes(city: _selectedCity);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityPrefKey, newCity);
  }

  void _reload() => setState(() {
        _future = _service.fetchTimes(city: _selectedCity);
      });

  int? _toMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0].trim());
    final m = int.tryParse(parts[1].trim());
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  String _formatRemaining(int diffMinutes) {
    final hours = diffMinutes ~/ 60;
    final mins = diffMinutes % 60;
    if (hours > 0) return '${hours}h ${mins}m';
    return '${mins}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Prayer times · $_selectedCity'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Row(
              children: [
                const Text('City: '),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _selectedCity,
                  items: _cities
                      .map(
                        (city) => DropdownMenuItem(
                          value: city,
                          child: Text(city),
                        ),
                      )
                      .toList(),
                  onChanged: _onCityChanged,
                ),
              ],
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
                  ('Imsak', times.imsak, Icons.access_time),
                  ('Fajr', times.fajr, Icons.nightlight),
                  ('Sunrise', times.sunrise, Icons.wb_sunny),
                  ('Dhuhr', times.dhuhr, Icons.wb_sunny),
                  ('Asr', times.asr, Icons.wb_cloudy),
                  ('Sunset', times.sunset, Icons.wb_twilight),
                  ('Maghrib', times.maghrib, Icons.brightness_3),
                  ('Isha', times.isha, Icons.dark_mode),
                ];

                final now = DateTime.now();
                final nowMinutes = now.hour * 60 + now.minute;
                int? nextIndex;
                for (var i = 0; i < rows.length; i++) {
                  final mins = _toMinutes(rows[i].$2);
                  if (mins != null && mins > nowMinutes) {
                    nextIndex = i;
                    break;
                  }
                }

                String nextLabel = 'All prayers for today have passed';
                if (nextIndex != null) {
                  final nextMins = _toMinutes(rows[nextIndex].$2)!;
                  nextLabel =
                      '${rows[nextIndex].$1} in ${_formatRemaining(nextMins - nowMinutes)}';
                }

                final colorScheme = Theme.of(context).colorScheme;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 2),
                      child: Text(
                        '${times.gregorianDate} · Malaysia method',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: Text(
                        nextLabel,
                        style:
                            Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        children: [
                          for (var i = 0; i < rows.length; i++) ...[
                            Builder(
                              builder: (context) {
                                final (name, time, icon) = rows[i];
                                final isNext = i == nextIndex;
                                final tile = ListTile(
                                  leading: Icon(icon),
                                  title: Text(name),
                                  trailing: Text(
                                    time,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                            fontWeight: FontWeight.bold),
                                  ),
                                );
                                if (isNext) {
                                  return Card(
                                    color: colorScheme.primaryContainer,
                                    child: tile,
                                  );
                                }
                                return tile;
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}