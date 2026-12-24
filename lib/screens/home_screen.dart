import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/links_screen.dart';
import 'package:campus_buddy_kict/screens/prayer_screen.dart';
import 'package:campus_buddy_kict/services/reminder_service.dart'; 

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Buddy KICT'),
        actions: [
          IconButton( // <- ADD
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () => ReminderService.showNow(
              'Campus Buddy KICT', 'Notifications are working!'),
          ), 
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.pushNamed(context, '/about'),
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => LinksScreen.share(),
          )
        ]
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: Icon(Icons.wb_twilight),
              title: Text('Prayer times'),
              subtitle: Text('Today in Kuala Lumpur'),
              trailing: Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => PrayerScreen()),
                );
              },
            )
          ),
          Card(child: ListTile(
            leading: Icon(Icons.link),
            title: Text('Campus links'),
            subtitle: Text('Websites, map, call, email, share'),
            trailing: Icon(Icons.chevron_right),
            onTap: () async {
              await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => LinksScreen()),
              );
            },
          )),
          Card(child: ListTile(
            onTap: () => Navigator.pushNamed(context, '/about'),
            leading: Icon(Icons.info_outline),
            title: Text('About Campus Buddy KICT'),
            trailing: Icon(Icons.chevron_right),
          )),
        ],
      )
    );
  }
}
