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
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];
  static const _prefKey = 'selected_prayer_city';

  final _service = PrayerService();
  String _selectedCity = 'Kuala Lumpur';
  late Future<PrayerTimes> _future;
  String? _pinnedPrayer; // Homework 7 #1: pinned prayer name for today

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(city: _selectedCity);
    _loadSavedCity();
  }

  Future<void> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    if (saved != null && _cities.contains(saved) && saved != _selectedCity) {
      setState(() {
        _selectedCity = saved;
        _future = _service.fetchTimes(city: _selectedCity);
      });
    }
  }

  Future<void> _onCityChanged(String? newCity) async {
    if (newCity == null || newCity == _selectedCity) return;
    setState(() {
      _selectedCity = newCity;
      _future = _service.fetchTimes(city: _selectedCity);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, newCity);
  }

  void _reload() => setState(() {
    _future = _service.fetchTimes(city: _selectedCity);
  });

  DateTime? _parseTodayTime(String hhmm, DateTime now) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return DateTime(now.year, now.month, now.day, h, m);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times'),
        actions: [
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedCity,
              items: _cities
                  .map((city) => DropdownMenuItem(
                value: city,
                child: Text(city),
              ))
                  .toList(),
              onChanged: _onCityChanged,
            ),
          ),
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
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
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
              ),
            );
          }

          final times = snapshot.data!;
          final rows = [
            ('Imsak', times.imsak, Icons.bedtime_outlined),
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Sunset', times.sunset, Icons.wb_twilight),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          // Move pinned prayer to index 0 (Homework 7 #1)
          if (_pinnedPrayer != null) {
            final idx = rows.indexWhere((r) => r.$1 == _pinnedPrayer);
            if (idx > 0) {
              final pinned = rows.removeAt(idx);
              rows.insert(0, pinned);
            }
          }

          final now = DateTime.now();
          int nextIndex = -1;
          String? countdownText;

          for (int i = 0; i < rows.length; i++) {
            final (name, time, _) = rows[i];
            final prayerDt = _parseTodayTime(time, now);
            if (prayerDt != null && prayerDt.isAfter(now)) {
              nextIndex = i;
              final diff = prayerDt.difference(now);
              final hours = diff.inHours;
              final mins = diff.inMinutes % 60;
              countdownText = hours > 0
                  ? '$name in ${hours}h ${mins}m'
                  : '$name in ${mins}m';
              break;
            }
          }

          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                  child: Text(
                    '${times.gregorianDate} · $_selectedCity (Malaysia method)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (countdownText != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                    child: Text(
                      countdownText,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                for (int index = 0; index < rows.length; index++)
                  Builder(
                    builder: (context) {
                      final (name, time, icon) = rows[index];
                      final isNext = index == nextIndex;
                      final isPinned = name == _pinnedPrayer;

                      final tile = ListTile(
                        leading: Icon(isPinned ? Icons.push_pin : icon),
                        title: Text(isPinned ? '$name (Pinned)' : name),
                        trailing: Text(
                          time,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      );

                      final rowWidget = isNext
                          ? Card(
                        color: Theme.of(context)
                            .colorScheme
                            .primaryContainer,
                        child: tile,
                      )
                          : tile;

                      return Dismissible(
                        key: ValueKey(name),
                        direction: DismissDirection.startToEnd,
                        background: Container(
                          color: Colors.amber.shade700,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.only(left: 24),
                          child: const Icon(Icons.push_pin, color: Colors.white),
                        ),
                        confirmDismiss: (_) async {
                          setState(() {
                            _pinnedPrayer = (_pinnedPrayer == name) ? null : name;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(_pinnedPrayer == name
                                  ? '$name pinned to top'
                                  : '$name unpinned'),
                            ),
                          );
                          return false; // snap back into top position
                        },
                        child: rowWidget,
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}