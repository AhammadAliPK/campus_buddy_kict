import 'package:flutter/material.dart';   
import 'package:campus_buddy_kict/models/prayer_times.dart';    // get the PrayerTimes model class so the prayer times can be displayed
import 'package:campus_buddy_kict/services/prayer_service.dart';  // get the PrayerService class so we can fetch prayer times from the internet

class PrayerScreen extends StatefulWidget {          // Stateful: so it can fetch prayer times from the internet and redraw when they arrive
  const PrayerScreen({super.key});        // constructor: create a PrayerScreen object. super.key = pass the key to the parent class (StatefulWidget) so Flutter can keep track of it and redraw it when needed

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();    // create the STATE object that holds the prayer times and redraws the screen when they arrive. the underscore _ = private, not visible outside this file
}

class _PrayerScreenState extends State<PrayerScreen> {    
  final _service = PrayerService();                   // create a PrayerService object so we can fetch prayer times from the internet
  late Future<PrayerTimes> _future;                   // the prayer times will arrive LATER, so we use a Future. late = it will be set later, not now

  @override
  void initState() {     // called ONCE when the screen opens, before build() runs to draw the screen. Used to start the request for prayer times
    super.initState();    
    _future = _service.fetchKlTimes();                // fetch prayer times for Kuala Lumpur from the internet and store the Future in _future. when the Future completes, the screen will redraw with the prayer times
  }

  void _reload() => setState(() {                     // called when the user presses the refresh button. setState() = "something changed, redraw the screen"
        _future = _service.fetchKlTimes();            // fetch prayer times for Kuala Lumpur from the internet again and store the Future in _future
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times · KL'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload), // refresh button in the top right. when pressed, call _reload() to fetch prayer times again
        ],
      ),
      body: FutureBuilder<PrayerTimes>(               // FutureBuilder = watch a Future (the prayer times) and redraw the screen when it completes
        future: _future,                              // set the Future to watch. when it completes, the screen will redraw with the prayer times
        builder: (context, snapshot) {                // snapshot = the current state of the Future. it has three states: waiting, error, and done, each will be checked and draw the screen accordingly
          if (snapshot.connectionState != ConnectionState.done) {   // STATE 1: still waiting
            return const Center(child: CircularProgressIndicator()); // show a spinning circle while waiting for the prayer times to arrive
          }
          if (snapshot.hasError) {                                   // STATE 2: failed (error)
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.wifi_off, size: 56),   // show a "no internet" icon
                  const SizedBox(height: 12),   // space between icon and text
                  Text('Could not load times\n${snapshot.error}',   // shows WHAT went wrong
                      textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton.icon(    // a button with an icon and text
                    onPressed: _reload,                              // when pressed, call _reload() to fetch prayer times again
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            );
          }
          final times = snapshot.data!;                              // STATE 3: success! 
          final rows = [                                             // a list of RECORDS:
            ('Fajr', times.fajr, Icons.nightlight),                  //  (name, time, icon)
            ('Sunrise', times.sunrise, Icons.wb_sunny),
            ('Dhuhr', times.dhuhr, Icons.wb_sunny),
            ('Asr', times.asr, Icons.wb_cloudy),
            ('Maghrib', times.maghrib, Icons.brightness_3),
            ('Isha', times.isha, Icons.dark_mode),
          ];
          final now = DateTime.now();                          // get the current time so we can highlight the next prayer time
          final nowMins = now.hour * 60 + now.minute;          // convert the current time to minutes since midnight, e.g. 13:15 → 13*60 + 15 = 795 minutes
          int mins(String t) {                                 // '13:15' → 795 minutes
            final parts = t.split(':');                        // ['13', '15']
            final h = int.tryParse(parts[0]) ?? 0;             // if the hour value is missing, return 0 instead of crashing
            final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;   // if the minute value is missing, return 0 instead of crashing
            return h * 60 + m;  
          }
          final nextIndex =
              rows.indexWhere((r) => mins(r.$2) > nowMins);    // first row still AHEAD of now
              // r.$2 = the record's 2nd value (the time). -1 if none left today
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),    // space around the date and next prayer time
                child: Column(
                  children: [
                    Text('${times.gregorianDate} · Malaysia method',    // show the date and method used to calculate prayer times
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      nextIndex == -1   // -1 when all prayer times have passed today. show "All done for today" instead of crashing
                          ? 'All done for today · Fajr is tomorrow'      // after Isha
                          : '${rows[nextIndex].$1} in '     // if nextIndex != -1, show the name of the next prayer time and how long until it arrives. $1 = the record's 1st value (the name)
                            '${(mins(rows[nextIndex].$2) - nowMins) ~/ 60}h '   // $2 = the record's 2nd value (the time). ~/ = integer division, e.g. 125 ~/ 60 = 2
                            '${(mins(rows[nextIndex].$2) - nowMins) % 60}m',    // % = minutes left over
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
              Expanded(                                              // expanded = take up all remaining space. without this, the ListView would be infinite height and crash
                child: ListView(
                  children: [
                    for (var i = 0; i < rows.length; i++)       // for loop: for each row, draw a card with the prayer time. i = 0..5
                      Card(
                        color: i == nextIndex                  // highlight the next prayer time
                            ? Theme.of(context).colorScheme.primaryContainer // highlight color if this is the next prayer time
                            : Colors.transparent,              // no → invisible card
                        elevation: i == nextIndex ? 1 : 0,     // highlight the next prayer time with a shadow. no → flat card
                        child: ListTile(
                          leading: Icon(rows[i].$3),           // $3 = icon
                          title: Text(rows[i].$1),             // $1 = name
                          trailing: Text(rows[i].$2,           // $2 = time
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold)),   // bold the time
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}