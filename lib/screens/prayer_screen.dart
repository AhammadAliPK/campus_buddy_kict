import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  final _prefs = SharedPreferencesAsync();
  String _selectedCity = 'Kuala Lumpur';
  String? _pinnedDate;
  final _pinnedPrayers = <String>[];
  AudioPlayer? _chime;
  int _fetchSequence = 0;
  bool _fajrOn = false;
  bool _updatingFajr = false;
  late final Future<void> _fajrStatus;

  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadSavedCity();
    _fajrStatus = _loadFajrStatus();
  }

  Future<void> _loadFajrStatus() async {
    try {
      final pending = await ReminderService.pendingIds();
      if (mounted) {
        setState(() => _fajrOn = pending.contains(ReminderService.fajrId));
      }
    } catch (error) {
      debugPrint('Could not read the Fajr reminder: $error');
    }
  }

  void _showReminderMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _toggleFajr() async {
    setState(() => _updatingFajr = true);
    try {
      await _fajrStatus;
      if (!mounted) return;
      if (_fajrOn) {
        await ReminderService.cancel(ReminderService.fajrId);
        if (mounted) setState(() => _fajrOn = false);
        return;
      }
      final request = _future;
      final PrayerTimes times;
      try {
        times = await request;
      } catch (_) {
        if (mounted) {
          _showReminderMessage(
            'Load prayer times before setting a Fajr reminder.',
          );
        }
        return;
      }
      if (!mounted || request != _future) return;
      final scheduled = await ReminderService.scheduleDailyFajr(times.fajr);
      if (!mounted) return;
      if (scheduled) {
        setState(() => _fajrOn = true);
        _showReminderMessage('Daily Fajr reminder set for ${times.fajr}.');
      } else {
        _showReminderMessage('Could not set a reminder for this Fajr time.');
      }
    } on ReminderPermissionDenied catch (error) {
      if (mounted) _showReminderMessage(error.message);
    } catch (_) {
      if (mounted) _showReminderMessage('Could not update the Fajr reminder.');
    } finally {
      if (mounted) setState(() => _updatingFajr = false);
    }
  }

  Future<PrayerTimes> _loadSavedCity() async {
    final savedCity = await _prefs.getString('selected_city');
    final cities = {'Kuala Lumpur', 'Kota Bharu', 'Putrajaya'};
    final city = cities.contains(savedCity) ? savedCity! : 'Kuala Lumpur';

    if (mounted) {
      setState(() {
        _selectedCity = city;
      });
    }

    return _service.fetchTimesForCity(city);
  }

  void _reload() {
    setState(() {
      _future = _fetchTimes(_selectedCity);
    });
  }

  Future<PrayerTimes> _fetchTimes(String city) async {
    final sequence = ++_fetchSequence;
    final times = await _service.fetchTimesForCity(city);
    if (mounted && sequence == _fetchSequence) unawaited(_playChime());
    return times;
  }

  Future<void> _playChime() async {
    try {
      await (_chime ??= AudioPlayer()).play(AssetSource('sounds/bell.wav'));
    } catch (error) {
      debugPrint('Could not play the prayer chime: $error');
    }
  }

  @override
  void dispose() {
    final chime = _chime;
    if (chime != null) unawaited(chime.dispose());
    super.dispose();
  }

  void _pinPrayer(String date, String prayer) {
    setState(() {
      if (_pinnedDate != date) {
        _pinnedDate = date;
        _pinnedPrayers.clear();
      }
      _pinnedPrayers.remove(prayer);
      _pinnedPrayers.insert(0, prayer);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: DropdownButton<String>(
          value: _selectedCity,
          isExpanded: true,
          items: const ['Kuala Lumpur', 'Kota Bharu', 'Putrajaya'].map((city) {
            return DropdownMenuItem(value: city, child: Text(city));
          }).toList(),
          onChanged: (city) async {
            if (city == null) return;
            setState(() {
              _selectedCity = city;
              _future = _fetchTimes(city);
            });
            await _prefs.setString('selected_city', city);
          },
        ),
        actions: [
          IconButton(
            tooltip: _fajrOn
                ? 'Cancel daily Fajr reminder'
                : 'Set daily Fajr reminder',
            icon: Icon(
              _fajrOn ? Icons.notifications_active : Icons.notifications_none,
            ),
            onPressed: _updatingFajr ? null : _toggleFajr,
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: FutureBuilder<PrayerTimes>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done &&
              !snapshot.hasData) {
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
            ('Imsak', times.imsak, Icons.nightlight),
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Sunset', times.sunset, Icons.nightlight),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          final now = DateTime.now();
          final currentMinutes = now.hour * 60 + now.minute;

          final upcomingIndex = rows.indexWhere((row) {
            final parts = row.$2.split(':');
            if (parts.length != 2) return false;
            final hour = int.tryParse(parts[0]);
            final minute = int.tryParse(parts[1]);
            if (hour == null || minute == null) return false;

            return hour * 60 + minute > currentMinutes;
          });

          final nextName = upcomingIndex < 0 ? null : rows[upcomingIndex].$1;
          final pinned = _pinnedDate == times.gregorianDate
              ? _pinnedPrayers
              : const <String>[];
          final orderedRows = [
            for (final name in pinned) rows.firstWhere((row) => row.$1 == name),
            for (final row in rows)
              if (!pinned.contains(row.$1)) row,
          ];

          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              try {
                await _future;
              } catch (_) {
                // FutureBuilder displays the error and Retry button.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${times.gregorianDate} · Malaysia method',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (final (name, time, icon) in orderedRows)
                  Dismissible(
                    key: ValueKey(name),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      alignment: AlignmentDirectional.centerStart,
                      padding: const EdgeInsetsDirectional.only(start: 20),
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      child: const Icon(Icons.push_pin),
                    ),
                    confirmDismiss: (_) async {
                      _pinPrayer(times.gregorianDate, name);
                      return false;
                    },
                    child: Card(
                      color: name == nextName
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                      child: ListTile(
                        leading: Icon(icon),
                        title: Text(name),
                        subtitle: pinned.contains(name)
                            ? const Text('Pinned for today')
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
        },
      ),
    );
  }
}
