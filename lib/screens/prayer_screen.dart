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
  static const _cities = [
    'Kuala Lumpur',
    'Kuantan',
    'Shah Alam',
    'George Town',
    'Johor Bahru',
  ];

  final _service = PrayerService();
  String _city = 'Kuala Lumpur';
  PrayerTimes? _latestTimes;
  final List<String> _pinnedOrder = [];
  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _initAndFetch();
  }

  Future<PrayerTimes> _initAndFetch() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCity = prefs.getString(_cityPrefKey);
    if (savedCity != null && _cities.contains(savedCity)) {
      _city = savedCity;
    }
    return _fetchForCity(_city);
  }

  Future<PrayerTimes> _fetchForCity(String city) async {
    final result = await _service.fetchTimes(city: city);
    if (mounted) {
      setState(() => _latestTimes = result);
    }
    return result;
  }

  void _reload() {
    setState(() {
      _latestTimes = null;
      _future = _fetchForCity(_city);
    });
  }

  Future<void> _changeCity(String newCity) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityPrefKey, newCity);
    if (!mounted) return;
    setState(() {
      _city = newCity;
      _latestTimes = null;
      _future = _fetchForCity(newCity);
    });
  }

  void _pinToTop(String prayerName) {
    setState(() {
      _pinnedOrder.remove(prayerName);
      _pinnedOrder.insert(0, prayerName);
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$prayerName pinned to top')));
  }

  List<(String, String, IconData)> _chronologicalRows(PrayerTimes times) => [
    ('Imsak', times.imsak, Icons.nights_stay),
    ('Fajr', times.fajr, Icons.nightlight),
    ('Sunrise', times.sunrise, Icons.wb_sunny),
    ('Dhuhr', times.dhuhr, Icons.wb_sunny),
    ('Asr', times.asr, Icons.wb_cloudy),
    ('Sunset', times.sunset, Icons.wb_twilight),
    ('Maghrib', times.maghrib, Icons.brightness_3),
    ('Isha', times.isha, Icons.dark_mode),
  ];

  List<(String, String, IconData)> _orderedRows(PrayerTimes times) {
    final base = _chronologicalRows(times);
    final pinned = <(String, String, IconData)>[];
    for (final name in _pinnedOrder) {
      final match = base.where((r) => r.$1 == name);
      if (match.isNotEmpty) pinned.add(match.first);
    }
    final rest = base.where((r) => !_pinnedOrder.contains(r.$1));
    return [...pinned, ...rest];
  }

  int? _toMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  /// Returns (nextPrayerName, countdownLabel) based on chronological schedule.
  (String?, String?) _nextPrayerInfo(PrayerTimes times) {
    final rows = _chronologicalRows(times);
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;

    for (final (name, time, _) in rows) {
      final targetMin = _toMinutes(time);
      if (targetMin != null && targetMin > nowMin) {
        final diff = targetMin - nowMin;
        final h = diff ~/ 60;
        final m = diff % 60;
        final label = h > 0 ? '$name in ${h}h ${m}m' : '$name in ${m}m';
        return (name, label);
      }
    }

    final fajrMin = _toMinutes(times.fajr);
    if (fajrMin != null) {
      final diff = (24 * 60 - nowMin) + fajrMin;
      final h = diff ~/ 60;
      final m = diff % 60;
      return (null, 'Fajr in ${h}h ${m}m');
    }

    return (null, null);
  }

  @override
  Widget build(BuildContext context) {
    final nextSummary =
        _latestTimes != null ? _nextPrayerInfo(_latestTimes!).$2 : null;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Prayer times — $_city'),
            if (nextSummary != null)
              Text(
                nextSummary,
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
          final rows = _orderedRows(times);
          final (nextName, _) = _nextPrayerInfo(times);

          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              try {
                await _future;
              } catch (_) {}
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${times.gregorianDate} · Malaysia method',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      DropdownButton<String>(
                        value: _city,
                        items: _cities
                            .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null && v != _city) {
                            _changeCity(v);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                for (final (name, time, icon) in rows)
                  Dismissible(
                    key: ValueKey('prayer_$name'),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 24),
                      child: const Row(
                        children: [
                          Icon(Icons.push_pin),
                          SizedBox(width: 8),
                          Text('Pin to top'),
                        ],
                      ),
                    ),
                    confirmDismiss: (_) async {
                      _pinToTop(name);
                      return false; // Snap row back after pinning to index 0
                    },
                    child: _buildPrayerTile(
                      context,
                      name: name,
                      time: time,
                      icon: icon,
                      isNext: name == nextName,
                      isPinned: _pinnedOrder.contains(name),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPrayerTile(
    BuildContext context, {
    required String name,
    required String time,
    required IconData icon,
    required bool isNext,
    required bool isPinned,
  }) {
    final tile = ListTile(
      leading: Icon(icon),
      title: Row(
        children: [
          Text(name),
          if (isPinned) ...[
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
    );

    if (isNext) {
      return Card(
        color: Theme.of(context).colorScheme.primaryContainer,
        child: tile,
      );
    }
    return tile;
  }
}