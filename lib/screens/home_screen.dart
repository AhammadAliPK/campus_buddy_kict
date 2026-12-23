import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/prayer_screen.dart';
import 'package:campus_buddy_kict/screens/links_screen.dart';
import 'package:campus_buddy_kict/screens/confirm_clear_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart';
import 'package:share_plus/share_plus.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Opens the confirmation screen, but cannot clear anything
  Future<void> _clearFavourites(BuildContext context) async {
    final sure = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ConfirmClearScreen()),
    );
    if (sure != true || !context.mounted) return;

    // The answer is true, but the favourites live inside the Courses
    // screen's State. Home has no way to reach them.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Home can't reach the favourites. Use the Courses tab."),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Buddy KICT'),
        actions: [
          // TEMPORARY: delete this IconButton after Checkpoint 2
          IconButton(
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () {                                      // <- UPDATE
              ReminderService.showNow(
                  'Campus Buddy KICT', 'Notifications are working!');
              ReminderService.schedule(                          // <- ADD
                999, 'Scheduled test',                           // <- ADD
                'If you see this 1 minute after tapping, it works',  // <- ADD
                DateTime.now().add(const Duration(minutes: 1)),  // <- ADD
              );                                                 // <- ADD
            },                                                   // <- UPDATE
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share',
            onPressed: () => SharePlus.instance.share(
              ShareParams(
                text: 'Campus Buddy KICT — built in CSCI 4311 at IIUM.',
              ),
            ),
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
              subtitle: const Text('Today in Kuala Lumpur'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PrayerScreen(),
                  ),
                );
              },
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
                  MaterialPageRoute(
                    builder: (_) => const LinksScreen(),
                  ),
                );
              },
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
          const SizedBox(height: 16),
          // The "clear all favourites" button
          FilledButton.tonalIcon(
            icon: const Icon(Icons.star_border),
            label: const Text('Clear all favourites'),
            onPressed: () => _clearFavourites(context),
          ),
        ],
      ),
    );
  }
}