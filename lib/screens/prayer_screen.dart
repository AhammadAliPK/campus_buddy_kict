import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

class _PrayerRow {
  final String name;
  final String time;
  final IconData icon;
  final bool isPrayer;

  const _PrayerRow(
    this.name,
    this.time,
    this.icon, {
    required this.isPrayer,
  });
}

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();

  late Future<PrayerTimes> _future;
  String _city = 'Kuala Lumpur';

  static const _cities = [
    'Kuala Lumpur',
    'Kuantan',
    'Penang',
    'Johor Bahru',
  ];
  static const _cityKey = 'prayer_city';

  final List<String> _pinned = [];
  int _pinVersion = 0;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(city: _city);
    _loadCity();
  }

  Future<void> _loadCity() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_cityKey);
    if (saved != null && saved != _city && mounted && _cities.contains(saved)) {
      setState(() {
        _city = saved;
        _future = _service.fetchTimes(city: _city);
      });
    }
  }

  Future<void> _rememberCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city);
  }

  void _reload() {
    setState(() {
      _future = _service.fetchTimes(city: _city);
    });
  }

  void _selectCity(String? city) {
    if (city == null || city == _city) {
      return;
    }
    setState(() {
      _city = city;
      _future = _service.fetchTimes(city: city);
    });
    _rememberCity(city);
  }

  static int? _minutes(String time) {
    final parts = time.split(':');
    if (parts.length != 2) {
      return null;
    }
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) {
      return null;
    }
    return h * 60 + m;
  }

  static String _formatDuration(int totalMinutes) {
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    if (h == 0) {
      return '${m}m';
    }
    return '${h}h ${m}m';
  }

  ({String name, String inText, bool tomorrow})? _nextPrayer(
    List<_PrayerRow> rows,
  ) {
    final prayers = rows.where((r) => r.isPrayer).toList();
    if (prayers.isEmpty) {
      return null;
    }
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    for (final r in prayers) {
      final m = _minutes(r.time);
      if (m != null && m > nowMin) {
        return (
          name: r.name,
          inText: _formatDuration(m - nowMin),
          tomorrow: false,
        );
      }
    }
    final first = prayers.first;
    final firstMin = _minutes(first.time) ?? 0;
    return (
      name: first.name,
      inText: _formatDuration(24 * 60 - nowMin + firstMin),
      tomorrow: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Prayer times · $_city'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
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
            _PrayerRow(
              'Imsak',
              times.imsak,
              Icons.bedtime_outlined,
              isPrayer: false,
            ),
            _PrayerRow('Fajr', times.fajr, Icons.nightlight,
                isPrayer: true),
            _PrayerRow('Sunrise', times.sunrise, Icons.wb_sunny,
                isPrayer: false),
            _PrayerRow('Dhuhr', times.dhuhr, Icons.wb_sunny,
                isPrayer: true),
            _PrayerRow('Asr', times.asr, Icons.wb_cloudy, isPrayer: true),
            _PrayerRow('Maghrib', times.maghrib, Icons.brightness_3,
                isPrayer: true),
            _PrayerRow('Sunset', times.sunset, Icons.wb_twilight,
                isPrayer: false),
            _PrayerRow('Isha', times.isha, Icons.dark_mode,
                isPrayer: true),
          ];

          final next = _nextPrayer(rows);

          // Pinned rows float to the top (Week 9 homework).
          final byName = {for (final r in rows) r.name: r};
          final ordered = <_PrayerRow>[
            for (final name in _pinned)
              if (byName.containsKey(name)) byName[name]!,
            for (final r in rows)
              if (!_pinned.contains(r.name)) r,
          ];

          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              try {
                await _future;
              } catch (_) {
                // The error screen will show it.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      const Icon(Icons.location_city),
                      const SizedBox(width: 8),
                      DropdownButton<String>(
                        value: _city,
                        items: _cities
                            .map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(c),
                              ),
                            )
                            .toList(),
                        onChanged: _selectCity,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    '${times.gregorianDate} · Malaysia method',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (next != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Text(
                      '${next.name}${next.tomorrow ? ' (tomorrow)' : ''} '
                      'in ${next.inText}',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                for (final row in ordered)
                  _buildPrayerTile(
                    row,
                    isNext: next != null && row.name == next.name,
                  ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Text(
                    'Swipe a row to the right to pin it at the top.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPrayerTile(_PrayerRow row, {required bool isNext}) {
    final theme = Theme.of(context);
    final tile = ListTile(
      leading: Icon(row.icon),
      title: Text(row.name),
      trailing: Text(
        row.time,
        style: theme.textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );

    final content = isNext
        ? Card(
            color: theme.colorScheme.primaryContainer,
            child: tile,
          )
        : tile;

    return Dismissible(
      key: ValueKey('${row.name}-$_pinVersion'),
      direction: DismissDirection.startToEnd,
      background: Container(
        color: Colors.green.shade400,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 24),
        child: const Icon(Icons.push_pin, color: Colors.white),
      ),
      onDismissed: (_) {
        setState(() {
          _pinned.remove(row.name);
          _pinned.insert(0, row.name);
          _pinVersion++;
        });
      },
      child: content,
    );
  }
}
