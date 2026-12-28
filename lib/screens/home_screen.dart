
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/links_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'package:campus_buddy_kict/screens/prayer_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Buddy KICT'),

        actions: [
          // NEW: Share button
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share Campus Buddy KICT',
            onPressed: () => SharePlus.instance.share(
              ShareParams(
                text: 'Campus Buddy KICT — built in CSCI 4311 at IIUM.',
              ),
            ),
          ),

          // Existing About button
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
              leading: Icon(Icons.wb_twilight),
              title: Text('Prayer times'),
              subtitle: Text('Today in Kuala Lumpur'), // ← NEW
              trailing: Icon(Icons.chevron_right),
              onTap: () async { // ← NEW
                await Navigator.push<bool>( // ← NEW
                  context, // ← NEW
                  MaterialPageRoute(builder: (_) => PrayerScreen()), // ← NEW
                ); // ← NEW
              }, // ← NEW
            ),
          ),

          Card(
            child: ListTile(
              leading: const Icon(Icons.link),
              title: const Text('Campus links'),
              subtitle: const Text('Websites, map, call, email, share'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push(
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
        ],
      ),
    );
  }
}
