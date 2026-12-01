import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/screens/links_screen.dart';
import 'package:campus_buddy_kict/screens/prayer_screen.dart';
import 'package:share_plus/share_plus.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _clearFavourites(BuildContext context) async {
    final sure = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const ConfirmScreen(
          question: 'Clear all favourites?',
        ),
      ),
    );
    if (sure != true || !context.mounted) return;
    // Home can't reach the favourites: they live in the Courses screen's State.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Can't clear from Home — use the Courses tab"),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Buddy KICT'),
        actions: [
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
          Card(child: ListTile(
            leading: const Icon(Icons.wb_twilight),
            title: const Text('Prayer times'),
            subtitle: const Text('Today · pick your city'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const PrayerScreen()),
              );
            },
          )),
          Card(child: ListTile(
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
          )),
          Card(child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About Campus Buddy KICT'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, '/about'),
          )),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            icon: const Icon(Icons.star_outline),
            label: const Text('Clear all favourites'),
            onPressed: () => _clearFavourites(context),
          ),
        ],
      ),
    );
  }
}
