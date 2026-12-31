
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchKlTimes();
  }

Future<void> _reload() async {
  setState(() {
    _future = _service.fetchKlTimes();
  });

  try {
    await _future;
  } catch (_) {
    // FutureBuilder displays the error.
  }
}

  int _nextPrayer(List<String> times) {
    final now = DateTime.now().toUtc().add(
      const Duration(hours: 8),
    );
    final currentMinutes = now.hour * 60 + now.minute;

    for (int i = 0; i < times.length; i++) {
      // Sunrise is not one of the five daily prayers.
      if (i == 1) continue;

      final parts = times[i].split(':');
      if (parts.length != 2) continue;

      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);

      if (hour == null || minute == null) continue;

      if (hour * 60 + minute > currentMinutes) {
        return i;
      }
    }

    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times'),
        actions: [
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<PrayerTimes>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_off, size: 48),
                  const SizedBox(height: 12),
                  const Text('Could not load prayer times'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _reload,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final times = snapshot.data!;

          final names = [
            'Fajr',
            'Sunrise',
            'Dhuhr',
            'Asr',
            'Maghrib',
            'Isha',
          ];

          final values = [
            times.fajr,
            times.sunrise,
            times.dhuhr,
            times.asr,
            times.maghrib,
            times.isha,
          ];

          final next = _nextPrayer(values);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '${times.gregorianDate} · Kuala Lumpur',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium,
                ),
              ),
Expanded(
  child: RefreshIndicator(
    onRefresh: _reload,
    child: ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: names.length,
                  itemBuilder: (context, index) {
                    return Card(
                      color: index == next
                          ? Theme.of(context)
                              .colorScheme
                              .primaryContainer
                          : null,
                      child: ListTile(
                        leading: const Icon(Icons.access_time),
                        title: Text(names[index]),
                        subtitle: index == next
                            ? const Text('Next prayer')
                            : null,
                        trailing: Text(values[index]),
                      ),
                    );
                  },
                ),
              ),
          ),],
          );
        },
      ),
    );
  }
}
