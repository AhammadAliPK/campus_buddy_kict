import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/prayer_screen.dart';
import 'package:campus_buddy_kict/screens/clear_favourites_screen.dart';
import 'package:campus_buddy_kict/screens/links_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart'; // <- ADD

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedCity = 'Kuala Lumpur';

  @override
  void initState() {
    super.initState();
    _loadSavedCity();
  }

  Future<void> _loadSavedCity() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCity = prefs.getString('selectedCity');

    if (!mounted) return;

    setState(() {
      _selectedCity = savedCity ?? 'Kuala Lumpur';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Buddy KICT'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.pushNamed(context, '/about'),
          ),

          IconButton(
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () {
              ReminderService.showNow(
                'Campus Buddy KICT',
                'Notifications are working!',
              );

              ReminderService.schedule(
                999,
                'Scheduled test',
                'If you see this 1 minute after tapping, it works',
                DateTime.now().add(const Duration(minutes: 1)),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.wb_twilight),
              title: const Text('Prayer times'),
              subtitle: Text('Today in $_selectedCity'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PrayerScreen()),
                );

                await _loadSavedCity();
              },
            ),
          ),

          Card(
            child: ListTile(
              leading: const Icon(Icons.link),
              title: const Text('Campus links'),
              subtitle: Text('Websites, map, call, email, share'), // ← NEW
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                // ← NEW
                await Navigator.push<bool>(
                  // ← NEW
                  context,
                  MaterialPageRoute(builder: (_) => LinksScreen()),
                );
              },
            ),
          ),

          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About Campus Buddy KICT'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pushNamed(context, '/about');
              },
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Clear all favourites'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final confirmed = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ClearFavouritesScreen(),
                  ),
                );

                if (confirmed == true) {
                  // Home cannot clear favourites because it
                  // does not own the courses list.
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
