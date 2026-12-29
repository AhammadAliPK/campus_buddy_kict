
import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import 'package:material_ui/material_ui.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final PrayerService _service = PrayerService();
  final AudioPlayer _audioPlayer = AudioPlayer();

  late Future<PrayerTimes> _future;
  Timer? _countdownTimer;

  DateTime _now = DateTime.now();

  static const Color _turquoise = Color(0xFF009FA3);
  static const Color _darkTurquoise = Color(0xFF007C80);
  static const Color _paleAqua = Color(0xFFE5F5F3);

  @override
  void initState() {
    super.initState();

    _future = _service.fetchKlTimes();

    // Update the countdown every second.
    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (mounted) {
          setState(() {
            _now = DateTime.now();
          });
        }
      },
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  // Refresh prayer times and play a chime after a successful refresh.
  Future<void> _reload() async {
    final request = _service.fetchKlTimes();
    setState(() {
      _future = request;
      _now = DateTime.now();
    });

    try {
      await request;
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource('sounds/bell.mp3'));
    } catch (_) {
      // FutureBuilder displays the API error. Do not play the chime on failure.
    }
  }

  // Find the next upcoming obligatory prayer.
  Map<String, dynamic> _getNextPrayer(PrayerTimes times) {
    final prayers = [
      {'name': 'Fajr', 'time': times.fajr},
      {'name': 'Dhuhr', 'time': times.dhuhr},
      {'name': 'Asr', 'time': times.asr},
      {'name': 'Maghrib', 'time': times.maghrib},
      {'name': 'Isha', 'time': times.isha},
    ];

    for (final prayer in prayers) {
      final parts = (prayer['time'] as String).split(':');

      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);

      final prayerDateTime = DateTime(
        _now.year,
        _now.month,
        _now.day,
        hour,
        minute,
      );

      if (prayerDateTime.isAfter(_now)) {
        return {
          'name': prayer['name'],
          'time': prayer['time'],
          'dateTime': prayerDateTime,
          'tomorrow': false,
        };
      }
    }

    // If all prayers have passed, use tomorrow's Fajr.
    final fajrParts = times.fajr.split(':');

    final tomorrowFajr = DateTime(
      _now.year,
      _now.month,
      _now.day + 1,
      int.parse(fajrParts[0]),
      int.parse(fajrParts[1]),
    );

    return {
      'name': 'Fajr',
      'time': times.fajr,
      'dateTime': tomorrowFajr,
      'tomorrow': true,
    };
  }

  // Format countdown into HH:MM:SS.
  String _formatCountdown(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1FAF9),

      appBar: AppBar(
        title: const Text(
          'Prayer Times · KL',
          style: TextStyle(
            color: _darkTurquoise,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _darkTurquoise,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh prayer times',
          ),
        ],
      ),

      body: FutureBuilder<PrayerTimes>(
        future: _future,
        builder: (context, snapshot) {

          // Loading state.
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: _turquoise,
              ),
            );
          }

          // Error state.
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      size: 55,
                      color: _turquoise,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Unable to load prayer times',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _reload,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          // Successfully loaded prayer times.
          final times = snapshot.data!;

          final nextPrayer = _getNextPrayer(times);

          final nextPrayerDateTime =
              nextPrayer['dateTime'] as DateTime;

          final remainingTime =
              nextPrayerDateTime.difference(_now);

          final countdown = _formatCountdown(remainingTime);

          final prayerList = [
            {
              'name': 'Fajr',
              'time': times.fajr,
              'icon': Icons.nightlight_rounded,
            },
            {
              'name': 'Sunrise',
              'time': times.sunrise,
              'icon': Icons.wb_sunny_rounded,
            },
            {
              'name': 'Dhuhr',
              'time': times.dhuhr,
              'icon': Icons.wb_sunny_rounded,
            },
            {
              'name': 'Asr',
              'time': times.asr,
              'icon': Icons.cloud_rounded,
            },
            {
              'name': 'Maghrib',
              'time': times.maghrib,
              'icon': Icons.nights_stay_rounded,
            },
            {
              'name': 'Isha',
              'time': times.isha,
              'icon': Icons.nightlight_round,
            },
          ];

          return RefreshIndicator(
            onRefresh: _reload,
            color: _turquoise,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [

              // Header panel.
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      _turquoise,
                      _darkTurquoise,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.mosque_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Prayer Times',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Kuala Lumpur, Malaysia',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${times.gregorianDate} · Malaysia method',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Next prayer panel.
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _paleAqua,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _turquoise,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.white,
                      child: Icon(
                        Icons.notifications_active_rounded,
                        color: _darkTurquoise,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'NEXT PRAYER',
                            style: TextStyle(
                              color: _darkTurquoise,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            nextPrayer['name'] as String,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: _darkTurquoise,
                            ),
                          ),
                          if (nextPrayer['tomorrow'] == true)
                            const Text(
                              'Tomorrow',
                              style: TextStyle(
                                fontSize: 11,
                                color: _darkTurquoise,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      nextPrayer['time'] as String,
                      style: const TextStyle(
                        color: _darkTurquoise,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Live countdown panel.
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      _darkTurquoise,
                      _turquoise,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: _turquoise.withValues(alpha: 0.18),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.timer_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'TIME UNTIL NEXT PRAYER',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      countdown,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Until ${nextPrayer['name']}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Today's prayer schedule heading.
              const Text(
                "Today's Schedule",
                style: TextStyle(
                  color: _darkTurquoise,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              // Prayer schedule with next prayer highlight.
              ...prayerList.map((prayer) {
                final isNextPrayer =
                    prayer['name'] == nextPrayer['name'];

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: isNextPrayer
                        ? _paleAqua
                        : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: isNextPrayer
                        ? Border.all(
                            color: _turquoise,
                            width: 1.5,
                          )
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isNextPrayer
                          ? _turquoise
                          : _paleAqua,
                      child: Icon(
                        prayer['icon'] as IconData,
                        color: isNextPrayer
                            ? Colors.white
                            : _darkTurquoise,
                        size: 20,
                      ),
                    ),
                    title: Row(
                      children: [
                        Text(
                          prayer['name'] as String,
                          style: TextStyle(
                            fontWeight: isNextPrayer
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isNextPrayer
                                ? _darkTurquoise
                                : Colors.black87,
                          ),
                        ),
                        if (isNextPrayer) ...[
                          const SizedBox(width: 8),
                          const Text(
                            'NEXT',
                            style: TextStyle(
                              color: _turquoise,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ],
                    ),
                    trailing: Text(
                      prayer['time'] as String,
                      style: const TextStyle(
                        color: _darkTurquoise,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              }),
              ],
            ),
          );
        },
      ),
    );
  }
}
