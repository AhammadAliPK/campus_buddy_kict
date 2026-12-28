import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_times_service.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  static const _cities = ['Gombak', 'Kuantan'];
  static const _fajrReminderId = 4311;

  String _city = _cities.first;
  late Future<PrayerTimes> _future;
  final _player = AudioPlayer();
  bool _dailyFajrOn = false;

  @override
  void initState() {
    super.initState();
    _future = PrayerTimesService.fetch(city: _city);
    _loadFajrReminderState();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _loadFajrReminderState() async {
    final scheduled = await ReminderService.isScheduled(_fajrReminderId);
    if (!mounted || scheduled == _dailyFajrOn) return;
    setState(() => _dailyFajrOn = scheduled);
  }

  Future<void> _reload() async {
    final future = PrayerTimesService.fetch(city: _city);

    setState(() {
      _future = future;
    });

    try {
      await future;
      await _player.play(AssetSource('sounds/bell.mp3'));
    } catch (_) {
      // FutureBuilder shows the error on screen.
    }
  }

  Future<void> _toggleDailyFajr() async {
    if (_dailyFajrOn) {
      await ReminderService.cancel(_fajrReminderId);
      if (!mounted) return;
      setState(() => _dailyFajrOn = false);
      return;
    }

    final allowed = await ReminderService.ensurePermission();
    if (!mounted) return;
    if (!allowed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Notifications are off. Turn them on in '
            '${ReminderService.permissionInstructions}.',
          ),
        ),
      );
      return;
    }

    PrayerTimes times;
    try {
      times = await _future;
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Load prayer times before turning on the Fajr reminder.',
          ),
        ),
      );
      return;
    }

    final fajr = times.timings['Fajr'] ?? '';
    final parts = fajr.split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) : null;

    if (hour == null || minute == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fajr time is not available.')),
      );
      return;
    }

    await ReminderService.scheduleDaily(
      _fajrReminderId,
      'Fajr prayer',
      'Fajr at $fajr',
      hour: hour,
      minute: minute,
    );

    if (!mounted) return;
    setState(() => _dailyFajrOn = true);
  }

  void _selectCity(String? city) {
    if (city == null || city == _city) return;

    setState(() {
      _city = city;
      _future = PrayerTimesService.fetch(city: _city);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times'),
        actions: [
          IconButton(
            icon: Icon(
              _dailyFajrOn
                  ? Icons.notifications_active
                  : Icons.notifications_none,
            ),
            tooltip: 'Daily Fajr reminder',
            onPressed: _toggleDailyFajr,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () => _reload(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: DropdownButtonFormField<String>(
              key: ValueKey(_city),
              initialValue: _city,
              decoration: const InputDecoration(
                labelText: 'Campus',
                prefixIcon: Icon(Icons.location_on),
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              items: _cities.map((city) {
                return DropdownMenuItem(value: city, child: Text(city));
              }).toList(),
              onChanged: _selectCity,
            ),
          ),
          Expanded(
            child: FutureBuilder<PrayerTimes>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const _LoadingView();
                }

                if (snapshot.hasError) {
                  return _ErrorView(
                    error: snapshot.error!,
                    onRetry: () => _reload(),
                  );
                }

                final times = snapshot.data;
                if (times == null) {
                  return _ErrorView(
                    error: 'No prayer times were returned.',
                    onRetry: () => _reload(),
                  );
                }

                return _PrayerTimesView(times: times, onRefresh: _reload);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading prayer times...'),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final err = error;
    final message = err is PrayerTimesException ? err.message : err.toString();

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Could not load prayer times',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerTimesView extends StatelessWidget {
  final PrayerTimes times;
  final Future<void> Function() onRefresh;

  const _PrayerTimesView({required this.times, required this.onRefresh});

  String? _nextPrayer(DateTime now) {
    final nowMinutes = now.hour * 60 + now.minute;

    for (final name in PrayerTimes.prayerNames) {
      final parts = (times.timings[name] ?? '').split(':');
      if (parts.length < 2) continue;

      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null || minute == null) continue;

      if (hour * 60 + minute > nowMinutes) return name;
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nextPrayer = _nextPrayer(DateTime.now());

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.location_on),
                      const SizedBox(width: 8),
                      Text(times.city, style: theme.textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(times.date, style: theme.textTheme.headlineSmall),
                  if (times.hijriDate.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      times.hijriDate,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          ...PrayerTimes.prayerNames.map((name) {
            final isSunrise = name == 'Sunrise';
            final isNext = name == nextPrayer;

            return Card(
              color: isNext ? theme.colorScheme.primaryContainer : null,
              child: ListTile(
                leading: Icon(_iconFor(name)),
                title: Text(name),
                subtitle: isSunrise
                    ? const Text('Marks the end of the Fajr window')
                    : null,
                trailing: Text(
                  times.timings[name] ?? '--:--',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          Text(
            'Source: Aladhan API · Muslim World League method',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String prayer) {
    switch (prayer) {
      case 'Fajr':
        return Icons.nights_stay;
      case 'Sunrise':
        return Icons.wb_twilight;
      case 'Dhuhr':
        return Icons.wb_sunny;
      case 'Asr':
        return Icons.wb_sunny_outlined;
      case 'Maghrib':
        return Icons.wb_twilight;
      case 'Isha':
        return Icons.nightlight_round;
      default:
        return Icons.access_time;
    }
  }
}
