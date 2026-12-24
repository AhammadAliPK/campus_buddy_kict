import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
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
  static const _cityKey = 'prayer_city';

  final _service = PrayerService();
  late Future<PrayerTimes> _future;
  String _city = PrayerService.cities.keys.first;
  Timer? _ticker;
  final _player = AudioPlayer(); // kept in the State, not created in build()

  // Homework 1: rows pinned to the top, newest pin first, for one date only.
  final List<String> _pinned = [];
  String? _pinnedDate;

  void _togglePin(String name, String date) {
    setState(() {
      if (_pinnedDate != date) {
        _pinned.clear(); // a new day -> yesterday's pins no longer apply
        _pinnedDate = date;
      }
      if (_pinned.contains(name)) {
        _pinned.remove(name); // swipe a pinned row again to unpin it
      } else {
        _pinned.insert(0, name);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _future = _loadSavedCityAndFetch(); // in a FIELD — see tip below
    // Re-check "now" every minute so the highlight and countdown stay current.
    _ticker = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _player.dispose();
    super.dispose();
  }

  // Reads the city saved last time (if any), then fetches its times.
  Future<PrayerTimes> _loadSavedCityAndFetch() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_cityKey);
    if (saved != null && PrayerService.cities.containsKey(saved) && mounted) {
      setState(() => _city = saved);
    }
    return _service.fetchTimes(_city);
  }

  void _reload() => setState(() {
    // Chime only once fresh times have actually arrived.
    _future = _service.fetchTimes(_city).then((times) {
      _player.play(AssetSource('sounds/bell.mp3'));
      return times;
    });
  });

  Future<void> _changeCity(String? city) async {
    if (city == null || city == _city) return;
    setState(() {
      _city = city;
      _future = _service.fetchTimes(city);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city);
  }

  // 'HH:MM' -> minutes since midnight, or null if the time is missing ('—').
  int? _toMinutes(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  List<(String, String, IconData, bool)> _rows(PrayerTimes times) => [
    // (name, time, icon, isPrayer) — only the 5 prayers can be "next".
    ('Imsak', times.imsak, Icons.bedtime, false),
    ('Fajr', times.fajr, Icons.nightlight, true),
    ('Sunrise', times.sunrise, Icons.wb_sunny, false),
    ('Dhuhr', times.dhuhr, Icons.wb_sunny, true),
    ('Asr', times.asr, Icons.wb_cloudy, true),
    ('Sunset', times.sunset, Icons.wb_twilight, false),
    ('Maghrib', times.maghrib, Icons.brightness_3, true),
    ('Isha', times.isha, Icons.dark_mode, true),
  ];

  // Index of the first prayer still ahead of now, or -1 if all have passed.
  int _nextPrayerIndex(List<(String, String, IconData, bool)> rows) {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;
    for (var i = 0; i < rows.length; i++) {
      final (_, time, _, isPrayer) = rows[i];
      final minutes = _toMinutes(time);
      if (isPrayer && minutes != null && minutes > nowMinutes) return i;
    }
    return -1;
  }

  // "Asr in 2h 15m"
  String _countdown(PrayerTimes times) {
    final rows = _rows(times);
    final i = _nextPrayerIndex(rows);
    if (i == -1) return 'All prayers done for today';
    final (name, time, _, _) = rows[i];
    final now = DateTime.now();
    final diff = _toMinutes(time)! - (now.hour * 60 + now.minute);
    final h = diff ~/ 60;
    final m = diff % 60;
    return h > 0 ? '$name in ${h}h ${m}m' : '$name in ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Prayer times · ${PrayerService.cities[_city]}'),
            // Same _future as the body — no extra request.
            FutureBuilder<PrayerTimes>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox.shrink();
                return Text(
                  _countdown(snapshot.data!),
                  style: Theme.of(context).textTheme.bodySmall,
                );
              },
            ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: DropdownButtonFormField<String>(
              // key forces a rebuild when the saved city is loaded
              key: ValueKey(_city),
              initialValue: _city,
              decoration: const InputDecoration(
                labelText: 'City',
                prefixIcon: Icon(Icons.location_city),
                border: OutlineInputBorder(),
              ),
              items: [
                for (final city in PrayerService.cities.keys)
                  DropdownMenuItem(value: city, child: Text(city)),
              ],
              onChanged: _changeCity,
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
                final rows = _rows(times);
                final nextIndex = _nextPrayerIndex(rows);
                final colors = Theme.of(context).colorScheme;

                // Homework 1: pins only count for the day they were made on.
                final pinned = _pinnedDate == times.gregorianDate
                    ? _pinned
                    : const <String>[];
                // Pinned rows first (most recent pin on top), then the rest
                // in their normal order. `i` stays the ORIGINAL index so the
                // next-prayer highlight still points at the right row.
                final order = [
                  for (final name in pinned)
                    rows.indexWhere((r) => r.$1 == name),
                  for (final (i, row) in rows.indexed)
                    if (!pinned.contains(row.$1)) i,
                ];

                return RefreshIndicator(
                  onRefresh: () async {
                    _reload(); // fetch again — same as the ⟳ button
                    try {
                      await _future; // spinner stays until data/error is back
                    } catch (_) {
                      // the error branch of the FutureBuilder shows it
                    }
                  },
                  child: ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          '${times.gregorianDate} · Malaysia method',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      for (final i in order)
                        Dismissible(
                          key: ValueKey(rows[i].$1),
                          // Homework 1: swipe left -> right to pin/unpin.
                          direction: DismissDirection.startToEnd,
                          background: Container(
                            color: colors.tertiaryContainer,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 24),
                            child: Icon(
                              pinned.contains(rows[i].$1)
                                  ? Icons.push_pin_outlined
                                  : Icons.push_pin,
                              color: colors.onTertiaryContainer,
                            ),
                          ),
                          // Return false so the row snaps back instead of
                          // being removed — we only reorder, never delete.
                          confirmDismiss: (_) async {
                            _togglePin(rows[i].$1, times.gregorianDate);
                            return false;
                          },
                          child: _buildRow(
                            context,
                            rows[i],
                            i == nextIndex,
                            pinned.contains(rows[i].$1),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // One prayer row: highlighted in a Card if it is the next prayer.
  Widget _buildRow(
    BuildContext context,
    (String, String, IconData, bool) row,
    bool isNext,
    bool isPinned,
  ) {
    final (name, time, icon, _) = row;
    final colors = Theme.of(context).colorScheme;
    if (!isNext) return _row(context, name, time, icon, pinned: isPinned);
    return Card(
      color: colors.primaryContainer,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: _row(
        context,
        name,
        time,
        icon,
        textColor: colors.onPrimaryContainer,
        pinned: isPinned,
      ),
    );
  }

  Widget _row(
    BuildContext context,
    String name,
    String time,
    IconData icon, {
    Color? textColor,
    bool pinned = false,
  }) {
    return ListTile(
      leading: Icon(icon, color: textColor),
      title: Row(
        children: [
          Text(name, style: TextStyle(color: textColor)),
          if (pinned) ...[
            const SizedBox(width: 6),
            Icon(Icons.push_pin, size: 16, color: textColor),
          ],
        ],
      ),
      trailing: Text(
        time,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold, color: textColor),
      ),
    );
  }
}
