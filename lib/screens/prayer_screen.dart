import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});
  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  late Future<PrayerTimes> _future;

  final List<String> _cities = ['Kuala Lumpur', 'Shah Alam', 'Johor Bahru'];

  String _selectedCity = 'Kuala Lumpur';

  @override
  void initState() {
    super.initState();
    // _future = _service.fetchTimes(_selectedCity);
    _future = _loadSavedCity();
  }

  Future<PrayerTimes> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();

    final savedCity = prefs.getString('selected_city');

    if (mounted && savedCity != null && _cities.contains(savedCity)) {
      setState(() {
        _selectedCity = savedCity;
      });
    }

    return _service.fetchTimes(_selectedCity);
  }

  Future<void> _saveCity(String city) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('selected_city', city);
  }

  void _reload() => setState(() {
    _future = _service.fetchTimes(_selectedCity);
  });
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Prayer times · $_selectedCity'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: FutureBuilder<PrayerTimes>(
        future: _future,
        // future: _service.fetchKlTimes(),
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
            ('Imsak', times.imsak, Icons.alarm),
            ('Fajr', times.fajr, Icons.nightlight),
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Sunset', times.sunset, Icons.wb_twilight),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Isha', times.isha, Icons.dark_mode),
          ];

          // Get the current time
          final now = DateTime.now();
          final currentMinutes = now.hour * 60 + now.minute;

          // Identify the next prayer
          String? nextPrayer;
          int? remainingMinutes;

          for (final (name, time, icon) in rows) {
            if (name == 'Imsak' || name == 'Sunrise' || name == 'Sunset')
              continue;

            final parts = time.split(':');

            if (parts.length != 2) continue;

            final hour = int.tryParse(parts[0]);
            final minute = int.tryParse(parts[1]);

            if (hour == null || minute == null) continue;

            final prayerMinutes = hour * 60 + minute;

            if (prayerMinutes > currentMinutes) {
              nextPrayer = name;
              remainingMinutes = prayerMinutes - currentMinutes;
              break;
            }
          }

          String countdown = '';

          if (remainingMinutes != null) {
            final hours = remainingMinutes ~/ 60;
            final minutes = remainingMinutes % 60;

            countdown = '$nextPrayer in ${hours}h ${minutes}m';
          }

          // return Column(
          //   children: [
          //     Padding(
          //       padding: const EdgeInsets.all(12),
          //       child: DropdownButtonFormField<String>(
          //         initialValue: _selectedCity,
          //         decoration: const InputDecoration(
          //           labelText: 'Select city',
          //           prefixIcon: Icon(Icons.location_city),
          //           border: OutlineInputBorder(),
          //         ),
          //         isExpanded: true,
          //         items: _cities.map((city) {
          //           return DropdownMenuItem<String>(
          //             value: city,
          //             child: Text(city),
          //           );
          //         }).toList(),
          //         onChanged: (value) async {
          //           if (value == null || value == _selectedCity) return;

          //           setState(() {
          //             _selectedCity = value;
          //             _future = _service.fetchTimes(_selectedCity);
          //           });
          //           await _saveCity(value);
          //         },
          //       ),
          //     ),

          //     Padding(
          //       padding: const EdgeInsets.all(12),
          //       child: Text(
          //         '${times.gregorianDate} · Malaysia method',
          //         style: Theme.of(context).textTheme.titleMedium,
          //       ),
          //     ),

          //     //Countdown to next prayer
          //     if (countdown.isNotEmpty)
          //       Padding(
          //         padding: const EdgeInsets.only(bottom: 12),
          //         child: Text(
          //           countdown,
          //           style: Theme.of(context).textTheme.titleMedium?.copyWith(
          //             color: Theme.of(context).colorScheme.primary,
          //             fontWeight: FontWeight.bold,
          //           ),
          //         ),
          //       ),

          //     Expanded(
          //       child: ListView(
          //         children: [
          //           for (final (name, time, icon) in rows)
          //             Card(
          //               color: name == nextPrayer
          //                   ? Theme.of(context).colorScheme.primaryContainer
          //                   : Colors.transparent,
          //               elevation: 0,
          //               child: ListTile(
          //                 leading: Icon(icon),
          //                 title: Text(name),
          //                 trailing: Text(
          //                   time,
          //                   style: Theme.of(context).textTheme.titleLarge
          //                       ?.copyWith(fontWeight: FontWeight.bold),
          //                 ),
          //               ),
          //             ),
          //         ],
          //       ),
          //     ),
          //   ],
          // );

          // return RefreshIndicator(
          //   onRefresh: () async {
          //     _reload();
          //     await _future;
          //     // try {
          //     //   await _future;
          //     // } catch (_) {
          //     //   // FutureBuilder handles the error.
          //     // }
          //   },
          //   child: ListView(
          //     // physics: const AlwaysScrollableScrollPhysics(),
          //     children: [
          //       // City selection dropdown
          //       Padding(
          //         padding: const EdgeInsets.all(12),
          //         child: DropdownButtonFormField<String>(
          //           initialValue: _selectedCity,
          //           decoration: const InputDecoration(
          //             labelText: 'Select city',
          //             prefixIcon: Icon(Icons.location_city),
          //             border: OutlineInputBorder(),
          //           ),
          //           isExpanded: true,
          //           items: _cities.map((city) {
          //             return DropdownMenuItem<String>(
          //               value: city,
          //               child: Text(city),
          //             );
          //           }).toList(),
          //           onChanged: (value) async {
          //             if (value == null || value == _selectedCity) return;

          //             setState(() {
          //               _selectedCity = value;
          //               _future = _service.fetchTimes(_selectedCity);
          //             });

          //             await _saveCity(value);
          //           },
          //         ),
          //       ),

          //       // Date
          //       Padding(
          //         padding: const EdgeInsets.all(12),
          //         child: Text(
          //           '${times.gregorianDate} · Malaysia method',
          //           textAlign: TextAlign.center,
          //           style: Theme.of(context).textTheme.titleMedium,
          //         ),
          //       ),

          //       // Countdown to next prayer
          //       if (countdown.isNotEmpty)
          //         Padding(
          //           padding: const EdgeInsets.only(bottom: 12),
          //           child: Text(
          //             countdown,
          //             textAlign: TextAlign.center,
          //             style: Theme.of(context).textTheme.titleMedium?.copyWith(
          //               color: Theme.of(context).colorScheme.primary,
          //               fontWeight: FontWeight.bold,
          //             ),
          //           ),
          //         ),

          //       // Prayer times
          //       for (final (name, time, icon) in rows)
          //         Card(
          //           color: name == nextPrayer
          //               ? Theme.of(context).colorScheme.primaryContainer
          //               : Colors.transparent,
          //           elevation: 0,
          //           child: ListTile(
          //             leading: Icon(icon),
          //             title: Text(name),
          //             trailing: Text(
          //               time,
          //               style: Theme.of(context).textTheme.titleLarge
          //                   ?.copyWith(fontWeight: FontWeight.bold),
          //             ),
          //           ),
          //         ),
          //     ],
          //   ),
          // );

          return RefreshIndicator(
            onRefresh: () async {
              _reload(); // fetch again — same as the refresh button
              await _future; // spinner stays until data/error is back
            },
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),

                  // City selection dropdown from previous homwork week8
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedCity,
                    decoration: const InputDecoration(
                      labelText: 'Select city',
                      prefixIcon: Icon(Icons.location_city),
                      border: OutlineInputBorder(),
                    ),
                    isExpanded: true,
                    items: _cities.map((city) {
                      return DropdownMenuItem<String>(
                        value: city,
                        child: Text(city),
                      );
                    }).toList(),
                    onChanged: (value) async {
                      if (value == null || value == _selectedCity) return;

                      setState(() {
                        _selectedCity = value;
                        _future = _service.fetchTimes(_selectedCity);
                      });
                      await _saveCity(value);
                    },
                  ),
                  // untill this one
                ),

                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${times.gregorianDate} · Malaysia method',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),

                //Countdown to next prayer, same as from previous homework week8
                if (countdown.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      countdown,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ), // until this one

                for (final (name, time, icon) in rows)
                  Card(
                    //wrapping this inslide card because to hihghlight the next prayer time from previous homework week8
                    color: name == nextPrayer
                        ? Theme.of(context).colorScheme.primaryContainer
                        : Colors.transparent,
                    elevation: 0,
                    // thats the reason why i use child: ListTile instead of ListTile directly.
                    child: ListTile(
                      leading: Icon(icon),
                      title: Text(name),
                      trailing: Text(
                        time,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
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
