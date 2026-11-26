import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/prayer_screen.dart';
import 'package:campus_buddy_kict/screens/campus_links_screen.dart';
import 'package:campus_buddy_kict/screens/clear_favourites_screen.dart';
import 'package:campus_buddy_kict/screens/links_screen.dart';

class HomeScreen extends StatelessWidget {
 const HomeScreen({super.key});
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
    ],
    ),
 body: ListView(
  padding: const EdgeInsets.all(16),
  children: [
    Card(
      child: ListTile(
        leading: const Icon(Icons.wb_twilight),
        title: const Text('Prayer times'),
        subtitle: Text('Today in Kuala Lumpur'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async { // ← NEW
 await Navigator.push<bool>( // ← NEW
 context, // ← NEW
 MaterialPageRoute( // ← NEW
 builder: (_) => PrayerScreen(), // ← NEW
            ),
          );
        },
      ),
    ),

    Card(
      child: ListTile(
        leading: const Icon(Icons.link),
        title: const Text('Campus links'),
        subtitle: Text('Websites, map, call, email, share'), // ← NEW
        trailing: const Icon(Icons.chevron_right),
        onTap: () async { // ← NEW
 await Navigator.push<bool>( // ← NEW
 context, 
            MaterialPageRoute(
              builder: (_) => LinksScreen(),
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
