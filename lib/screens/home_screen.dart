import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/campus_map_screen.dart';
import 'package:campus_buddy_kict/screens/confirm_screen.dart';
import 'package:campus_buddy_kict/screens/links_screen.dart';
import 'package:campus_buddy_kict/screens/prayer_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _prayerCity = 'Kuala Lumpur';

  @override
  void initState() {
    super.initState();
    _loadPrayerCity();
  }

  /// Read the city chosen on the Prayer screen (default: Kuala Lumpur).
  Future<void> _loadPrayerCity() async {
    try {
      final saved =
          (await SharedPreferences.getInstance()).getString(kPrayerCityPref);
      if (saved != null && mounted) setState(() => _prayerCity = saved);
    } catch (_) {}
  }

  // Exercise: Home asks for confirmation, but cannot clear the favourites.
  Future<void> _clearFavourites(BuildContext context) async {
    final yes = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const ConfirmScreen(
            message: 'Clear all your starred courses?'),
      ),
    );
    if (yes == true && context.mounted) {
      // The favourites live inside the Courses screen's State, which Home
      // cannot reach: Home and Courses are siblings, and a State object is
      // private to its own widget. Nothing is passed between them, so there
      // is nothing for Home to modify. The fix is state management: keep the
      // courses list in one shared place above both tabs (the shell, or a
      // provider-style object) that either screen can read and change.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Home can\'t reach the favourites — '
              'use the Clear button on the Courses tab.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Buddy KICT'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share',
            onPressed: () => SharePlus.instance.share(ShareParams(
                text: 'Campus Buddy KICT — built in CSCI 4311 at IIUM.')),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'About',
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
              subtitle: Text('Today in $_prayerCity'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const PrayerScreen()),
                );
                _loadPrayerCity(); // city may have changed on that screen
              },
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.map),
              title: const Text('Campus map'),
              subtitle: const Text('Pinch to zoom'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CampusMapScreen()),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.link),
              title: const Text('Campus links'),
              subtitle: const Text('Websites, map, call, email, share'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const LinksScreen()),
              ),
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
          OutlinedButton.icon(
            icon: const Icon(Icons.star_border),
            label: const Text('Clear all favourites'),
            onPressed: () => _clearFavourites(context),
          ),
        ],
      ),
    );
  }
}
