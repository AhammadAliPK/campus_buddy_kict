import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:campus_buddy_kict/screens/links_screen.dart';
import 'package:campus_buddy_kict/screens/prayer_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart'; // Week 10 TEMP

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _shareApp() => SharePlus.instance.share(
        ShareParams(text: 'Campus Buddy KICT — built in CSCI 4311 at IIUM.'),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Buddy KICT'),
        actions: [
          // ===== Week 10 TEMP test button — DELETE after Checkpoint 2 =====
          IconButton(
            icon: const Icon(Icons.notifications_active_outlined),
            tooltip: 'Test notifications',
            onPressed: () {
              ReminderService.showNow(
                  'Campus Buddy KICT', 'Notifications are working!');
              ReminderService.schedule(
                999,
                'Scheduled test',
                'If you see this 1 minute after tapping, it works',
                DateTime.now().add(const Duration(minutes: 1)),
              );
            },
          ),
          // ===== end of TEMP =====
          // Week 6 — About page (named route)
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'About',
            onPressed: () => Navigator.pushNamed(context, '/about'),
          ),
          // Week 7 — share
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share Campus Buddy KICT',
            onPressed: _shareApp,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ---- Week 8: Prayer times ----
          Card(
            child: ListTile(
              leading: const Icon(Icons.access_time),
              title: const Text('Prayer times'),
              subtitle: const Text('Today in Kuala Lumpur'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const PrayerScreen()),
                );
              },
            ),
          ),

          // ---- Week 7: Campus links ----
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

          // ---- Week 6: About ----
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