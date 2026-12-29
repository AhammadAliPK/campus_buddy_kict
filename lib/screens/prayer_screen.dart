
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_services.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  final AudioPlayer _audioPlayer = AudioPlayer();

  late Future<PrayerTimes> _future;
  Timer? _countdownTimer;

  bool _chimePlayed = false;

  @override
  void initState() {
    super.initState();

    _future = _service.fetchKlTimes();

    _countdownTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) {
        if (mounted) {
          setState(() {});
        }
      },
    );
  }

  Future<void> _playChime() async {
    if (_chimePlayed) return;

    _chimePlayed = true;

    try {
      await _audioPlayer.play(
        AssetSource('sounds/bell.mp3'),
      );
    } catch (e) {
      debugPrint('Prayer chime error: $e');
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _chimePlayed = false;
      _future = _service.fetchKlTimes();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times · KL'),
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

          // LOADING STATE
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // ERROR STATE
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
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

          // SUCCESS STATE
          if (snapshot.hasData) {
            _playChime();
          }

          final times = snapshot.data!;

          final rows = [
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          // FIND NEXT PRAYER
          final now = DateTime.now();
          final currentMinutes = now.hour * 60 + now.minute;

          final nextPrayerIndex = rows.indexWhere((row) {
            final parts = row.$2.split(':');

            final hour = int.tryParse(parts[0]);
            final minute = int.tryParse(parts[1]);

            if (hour == null || minute == null) {
              return false;
            }

            final prayerMinutes = hour * 60 + minute;

            return prayerMinutes > currentMinutes;
          });

          // CALCULATE COUNTDOWN
          String countdown = '';
          String nextPrayerName = '';

          if (nextPrayerIndex != -1) {
            final nextPrayer = rows[nextPrayerIndex];
            final parts = nextPrayer.$2.split(':');

            final prayerTime = DateTime(
              now.year,
              now.month,
              now.day,
              int.parse(parts[0]),
              int.parse(parts[1]),
            );

            final difference = prayerTime.difference(now);

            final hours = difference.inHours;
            final minutes = difference.inMinutes % 60;

            nextPrayerName = nextPrayer.$1;
            countdown = '${hours}h ${minutes}m';
          }

          // PULL DOWN TO REFRESH
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              await _future;
            },

            child: ListView(
              children: [

                // DATE HEADER
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${times.gregorianDate} · Malaysia method',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),

                // NEXT PRAYER COUNTDOWN
                if (nextPrayerIndex != -1)
                  Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    color: Theme.of(context)
                        .colorScheme
                        .secondaryContainer,
                    child: ListTile(
                      leading: const Icon(Icons.access_time),

                      title: Text(
                        'Next Prayer: $nextPrayerName',
                      ),

                      subtitle: const Text('Time remaining'),

                      trailing: Text(
                        countdown,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('No more prayer times today'),
                  ),

                // PRAYER TIMES LIST
                for (int i = 0; i < rows.length; i++)
                  Card(
                    color: i == nextPrayerIndex
                        ? Theme.of(context)
                            .colorScheme
                            .primaryContainer
                        : null,

                    child: ListTile(
                      leading: Icon(rows[i].$3),

                      title: Text(rows[i].$1),

                      trailing: Text(
                        rows[i].$2,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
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
