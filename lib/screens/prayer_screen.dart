import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_buddy_kict/models/prayer_times.dart';
import 'package:campus_buddy_kict/services/prayer_service.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';   

const _cities = ['Kuala Lumpur', 'Kuantan', 'Johor Bahru'];
const _cityKey = 'prayer_city';
const _fajrKey = 'fajr_reminder_on';   
const _fajrId = 7001;                  

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService();
  final _player = AudioPlayer();
  bool _fajrOn = false;   
  String _city = _cities.first;
  late Future<PrayerTimes> _future;
  final List<String> _pinned = []; 

  @override
  void initState() {
    super.initState();
    _future = _service.fetchTimes(_city);
    _loadSaved();   // <- UPDATE
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  
  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_cityKey);
    if (!mounted) return;
    if (saved != null && saved != _city && _cities.contains(saved)) {
      setState(() {
        _city = saved;
        _future = _service.fetchTimes(_city);
      });
    }

    
    final wasOn = prefs.getBool(_fajrKey) ?? false;
    if (!wasOn || !await ReminderService.hasPermission()) return;
    if (!mounted) return;
    setState(() => _fajrOn = true);
    await _refreshFajr();
  }

  Future<void> _changeCity(String? city) async {
    if (city == null || city == _city) return;
    setState(() {
      _city = city;
      _future = _service.fetchTimes(_city);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city);
    await _refreshFajr();   
  }

  // HW 1: from here
  Future<void> _scheduleFajr(PrayerTimes times) async {
    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(times.fajr);
    if (match == null) throw FormatException('Bad Fajr time: ${times.fajr}');
    await ReminderService.scheduleDaily(
      _fajrId,
      'Prayer reminder',
      'Fajr at ${match[0]}', 
      int.parse(match[1]!),
      int.parse(match[2]!),
    );
  }

  // Fajr moves a little each day, so use the newest time whenever we load one
  Future<void> _refreshFajr() async {
    if (!_fajrOn) return;
    final future = _future;
    try {
      final times = await future;
      if (!_fajrOn || future != _future) return; 
      await _scheduleFajr(times);
    } catch (_) {
      
    }
  }

  void _showMessage(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 6),
      ));

  // AppBar bell tapped
  Future<void> _toggleFajr() async {
    final turnOn = !_fajrOn;
    if (turnOn) {
      // HW 2: never fail silently
      final allowed = await ReminderService.hasPermission();
      if (!mounted) return;
      if (!allowed) {
        _showMessage(ReminderService.deniedMessage);
        return;
      }
      try {
        await _scheduleFajr(await _future);
      } catch (_) {
        if (mounted) _showMessage('Could not set the reminder. Load the times first.');
        return;
      }
    } else {
      await ReminderService.cancel(_fajrId);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_fajrKey, turnOn);
    if (!mounted) return;
    setState(() => _fajrOn = turnOn);
    _showMessage(turnOn ? 'Daily Fajr reminder on' : 'Daily Fajr reminder off');
  }
  // HW 1: to here

  // swipe right pins a row to the top; swipe a pinned row again to unpin
  void _togglePin(String name) => setState(() {
        if (_pinned.remove(name)) return; 
        _pinned.insert(0, name);
      });

  Future<void> _reload() async {
    final future = _service.fetchTimes(_city);
    setState(() {
      _future = future;
    });

    try {
      await future;
    } catch (_) {
      return; 
    }
    
    if (!mounted || future != _future) return;
    await _refreshFajr();   // <- ADD
    if (!mounted) return;   // <- ADD
    await _player.play(AssetSource('sounds/bell.mp3'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Prayer times · $_city'),
        actions: [
          IconButton(                                  
            icon: Icon(_fajrOn                         
                ? Icons.notifications_active           
                : Icons.notifications_none),           
            tooltip: 'Daily Fajr reminder',            
            onPressed: _toggleFajr,                    
          ),                                           
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                const Icon(Icons.location_city),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButton<String>(
                    value: _city,
                    isExpanded: true,
                    items: [
                      for (final c in _cities)
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: _changeCity,
                  ),
                ),
              ],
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
                        Text('Could not load times\n${snapshot.error}',
                            textAlign: TextAlign.center),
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
                  ('Imsak', times.imsak, Icons.bedtime),
                  ('Fajr', times.fajr, Icons.nightlight),
                  ('Sunrise', times.sunrise, Icons.wb_sunny),
                  ('Dhuhr', times.dhuhr, Icons.wb_sunny),
                  ('Asr', times.asr, Icons.wb_cloudy),
                  ('Sunset', times.sunset, Icons.wb_twilight),
                  ('Maghrib', times.maghrib, Icons.brightness_3),
                  ('Isha', times.isha, Icons.dark_mode),
                ];
                // pinned rows first (in pin order), then the rest
                final ordered = [
                  for (final n in _pinned) ...rows.where((r) => r.$1 == n),
                  ...rows.where((r) => !_pinned.contains(r.$1)),
                ];
                return RefreshIndicator(
                  onRefresh: () async {
                    _reload(); // fetch again — same as the refresh button
                    await _future; 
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
                      for (final (name, time, icon) in ordered)
                        Dismissible(
                          key: ValueKey(name),
                          direction: DismissDirection.startToEnd, 
                          background: Container(
                            color: Colors.teal.shade400,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 24),
                            child: Icon(
                              _pinned.contains(name)
                                  ? Icons.push_pin_outlined
                                  : Icons.push_pin,
                              color: Colors.white,
                            ),
                          ),
                          confirmDismiss: (_) async {
                            _togglePin(name);
                            return false; 
                          },
                          child: ListTile(
                            leading: Icon(icon),
                            title: Text(name),
                            subtitle: _pinned.contains(name)
                                ? const Text('Pinned')
                                : null,
                            trailing: Text(
                              time,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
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
}