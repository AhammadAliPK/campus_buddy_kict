import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/links_screen.dart';
import 'package:campus_buddy_kict/screens/prayer_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Buddy KICT'),
        actions: [
          // TEMP (Week 10 Steps 8 + 11): delete after Checkpoint 2
          IconButton(
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () {
              ReminderService.showNow(
                  'Campus Buddy KICT', 'Notifications are working!');
              ReminderService.schedule(
                999, 'Scheduled test',
                'If you see this 1 minute after tapping, it works',
                DateTime.now().add(const Duration(minutes: 1)),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => SharePlus.instance.share(ShareParams(
                text: 'Campus Buddy KICT — built in CSCI 4311 at IIUM.')),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.pushNamed(context, '/about'),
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
              subtitle: Text('Today in Kuala Lumpur'),             // ← NEW
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {                                   // ← NEW
                await Navigator.push<bool>(                       // ← NEW
                  context,                                        // ← NEW
                  MaterialPageRoute(builder: (_) => PrayerScreen()), // ← NEW
                );                                                // ← NEW
              },                                                  // ← NEW
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.link),
              title: const Text('Campus links'),
              subtitle: Text('Websites, map, call, email, share'), // ← NEW
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {                                   // ← NEW
                await Navigator.push<bool>(                       // ← NEW
                  context,                                        // ← NEW
                  MaterialPageRoute(builder: (_) => LinksScreen()), // ← NEW
                );                                                // ← NEW
              },                                                  // ← NEW
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About Campus Buddy KICT'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pushNamed(context, '/about'),
            ),
          ),
        ],
      ),
    );
  }
}
