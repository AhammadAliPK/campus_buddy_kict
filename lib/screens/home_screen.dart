import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:campus_buddy_kict/screens/links_screen.dart';
import 'package:campus_buddy_kict/screens/prayer_screen.dart';
import 'package:campus_buddy_kict/screens/news_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart'; // <- ADD

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _shareApp() {
    SharePlus.instance.share(
      ShareParams(text: 'Campus Buddy KICT — built in CSCI 4311 at IIUM.'),
    );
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
            icon: const Icon(Icons.share),
            onPressed: _shareApp,
          ),
          IconButton( // <- ADD
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () {                                       // <- UPDATE
              ReminderService.showNow(
                'Campus Buddy KICT', 'Notifications are working!');
              ReminderService.schedule(                           // <- ADD
                999, 'Scheduled test',
                'If you see this 1 minute after tapping, it works',
                DateTime.now().add(const Duration(minutes: 1)),
              );                                                  // <- ADD
            },                                                    // <- UPDATE
          ), // <- ADD
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: Icon(Icons.wb_twilight),
              title: Text('Prayer times'),
              subtitle: Text('Today in Kuala Lumpur'),               // ‹ NEW
              trailing: Icon(Icons.chevron_right),
              onTap: () async {                                      // ‹ NEW
                await Navigator.push<bool>(                          // ‹ NEW
                  context,                                           // ‹ NEW
                  MaterialPageRoute(builder: (_) => PrayerScreen()), // ‹ NEW
                );                                                   // ‹ NEW
              },                                                     // ‹ NEW
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.link),
              title: const Text('Campus links'),
              subtitle: const Text('Websites, map, call, email, share'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const LinksScreen()),
                );
              },
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.newspaper),
              title: const Text('Campus news'),
              subtitle: const Text('Announcements, events, and posts'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => NewsScreen()),
                );
              },
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('About Campus Buddy KICT'),
              trailing: Icon(Icons.chevron_right),
              onTap: () => Navigator.pushNamed(context, '/about'),
            ),
          ),
        ],
      ),
    );
  }
}

class StubScreen extends StatelessWidget {
  const StubScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text('$title coming soon')),
    );
  }
}
