import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  static const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];

  static const _cityKey = 'prayer_times_city';

  static const _prayerNames = {'Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'};

  static const _pinKey = 'prayer_times_daily_pin';
  String? _pinnedName;
  String? _pinnedDay;

  final _service = PrayerService();
  final _preferences = SharedPreferencesAsync();

  String _selectedCity = 'Kuala Lumpur';
  bool _restoringCity = true;
  bool _savingCity = false;

  bool _keepRowsWhileLoading = false;
  late Future<PrayerTimes> _future;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();

    _future = _restoreCityAndFetchTimes();

    // Update the countdown without making another API request.
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<PrayerTimes> _restoreCityAndFetchTimes() async {
    var city = 'Kuala Lumpur';
    String? savedPin;

    try {
      final savedCity = await _preferences.getString(_cityKey);

      if (savedCity != null && _cities.contains(savedCity)) {
        city = savedCity;
      }
      savedPin = await _preferences.getString(_pinKey);
    } catch (error) {
      debugPrint('Could not restore the saved city: $error');
    }

    if (mounted) {
      setState(() {
        _selectedCity = city;
        _restoringCity = false;
        final parts = savedPin?.split('|');
        if (parts != null && parts.length == 2) {
          _pinnedDay = parts.first;
          _pinnedName = parts.last;
        }
      });
    }

    return _service.fetchTimes(city: city);
  }

  Future<void> _changeCity(String? city) async {
    if (city == null ||
        city == _selectedCity ||
        _restoringCity ||
        _savingCity) {
      return;
    }

    setState(() {
      _selectedCity = city;
      _savingCity = true;
      _keepRowsWhileLoading = false;
      _future = _service.fetchTimes(city: city);
    });

    try {
      await _preferences.setString(_cityKey, city);
    } catch (error) {
      debugPrint('Could not save the selected city: $error');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('City changed, but could not save it for next time.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _savingCity = false;
        });
      }
    }
  }

  Future<void> _reload({bool keepRows = false}) async {
    if (_restoringCity) return;
    final request = _service.fetchTimes(city: _selectedCity);
    setState(() {
      _keepRowsWhileLoading = keepRows;
      _future = request;
    });

    try {
      await request;
    } catch (error) {
      // FutureBuilder shows the error and Retry button for this request.
      debugPrint('Prayer time refresh failed: $error');
    }
  }

  DateTime? _timeToday(String value, DateTime now) {
    final parts = value.split(':');

    if (parts.length != 2) {
      return null;
    }

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return null;
    }

    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  String _countdown(DateTime nextTime, DateTime now) {
    final totalMinutes = (nextTime.difference(now).inSeconds / 60).ceil();
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    if (hours == 0) {
      return '${minutes}m';
    }

    return '${hours}h ${minutes}m';
  }

  String _dayKey(DateTime day) => '${day.year}-${day.month}-${day.day}';

  Future<bool> _pinForToday(String name) async {
    final day = _dayKey(DateTime.now());
    setState(() {
      _pinnedDay = day;
      _pinnedName = name;
    });
    try {
      await _preferences.setString(_pinKey, '$day|$name');
    } catch (error) {
      debugPrint('Could not save the pinned row: $error');
    }
    // This swipe moves a row within the list, so cancel the dismissal.
    return false;
  }

  Widget _buildTimes(PrayerTimes times) {
    final now = DateTime.now();
    final colours = Theme.of(context).colorScheme;

    final rows = <(String, String, IconData)>[
      ('Imsak', times.imsak, Icons.access_time),
      ('Fajr', times.fajr, Icons.nightlight),
      ('Sunrise', times.sunrise, Icons.wb_sunny),
      ('Dhuhr', times.dhuhr, Icons.wb_sunny),
      ('Asr', times.asr, Icons.wb_cloudy),
      ('Sunset', times.sunset, Icons.wb_twilight),
      ('Maghrib', times.maghrib, Icons.brightness_3),
      ('Isha', times.isha, Icons.dark_mode),
    ];

    String? nextPrayer;
    DateTime? nextTime;

    for (final (name, time, _) in rows) {
      // Only the five prayers qualify for the next-prayer highlight.
      if (!_prayerNames.contains(name)) {
        continue;
      }

      final prayerTime = _timeToday(time, now);

      if (prayerTime != null && prayerTime.isAfter(now)) {
        nextPrayer = name;
        nextTime = prayerTime;
        break;
      }
    }

    final countdownText = nextTime != null
        ? '$nextPrayer in ${_countdown(nextTime, now)}'
        : 'All prayers for today have passed.';

    // Find the next prayer chronologically before moving the pinned row.
    final pinned = _pinnedDay == _dayKey(now) ? _pinnedName : null;
    final pinnedIndex = rows.indexWhere((row) => row.$1 == pinned);
    if (pinnedIndex > 0) {
      rows.insert(0, rows.removeAt(pinnedIndex));
    }

    return RefreshIndicator(
      onRefresh: () => _reload(keepRows: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              children: [
                Text(
                  countdownText,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colours.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${times.gregorianDate} · $_selectedCity',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const Divider(),
          for (final (name, time, icon) in rows)
            Dismissible(
              key: ValueKey(name),
              direction: DismissDirection.startToEnd,
              background: Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 24),
                color: colours.primaryContainer,
                child: const Icon(Icons.push_pin),
              ),
              confirmDismiss: (_) => _pinForToday(name),
              child: Card(
                color: name == nextPrayer ? colours.primaryContainer : null,
                child: ListTile(
                  leading: Icon(name == pinned ? Icons.push_pin : icon),
                  title: Text(name),
                  subtitle: name == nextPrayer
                      ? const Text('Next prayer')
                      : null,
                  trailing: Text(
                    time,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildError(Object? error) {
    final message = error is TimeoutException
        ? 'The request took too long. Please try again.'
        : error is FormatException
        ? 'The server returned an unexpected response. Please try again.'
        : 'Please try again. If it keeps failing, check your connection.';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off, size: 56),
            const SizedBox(height: 12),
            Text(
              'Could not load times for $_selectedCity.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times'),
        actions: [
          IconButton(
            onPressed: _restoringCity ? null : _reload,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh prayer times',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Text('City:'),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButton<String>(
                    value: _selectedCity,
                    isExpanded: true,
                    items: [
                      for (final city in _cities)
                        DropdownMenuItem<String>(
                          value: city,
                          child: Text(city),
                        ),
                    ],
                    onChanged: _restoringCity || _savingCity
                        ? null
                        : _changeCity,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<PrayerTimes>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done &&
                    !(_keepRowsWhileLoading && snapshot.hasData)) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return _buildError(snapshot.error);
                }

                return _buildTimes(snapshot.data!);
              },
            ),
          ),
        ],
      ),
    );
  }
}