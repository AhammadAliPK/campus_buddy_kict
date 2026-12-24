
import 'package:material_ui/material_ui.dart';
import 'confirm_screen.dart';
import 'package:campus_buddy_kict/screens/links_screen.dart';
import 'package:share_plus/share_plus.dart';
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
          // Week 10 Step 8: temporary test button (delete after Checkpoint 2)
          IconButton(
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
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'About',
            onPressed: () => Navigator.pushNamed(context, '/about'),
          ),
          IconButton(
            icon: const Icon(Icons.star_border),
            tooltip: 'Clear all favourites',
            onPressed: () async {
              final yes = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => const ConfirmScreen(
                      message: 'This will clear all favourites.'),
                ),
              );
              if (!context.mounted) return;
              if (yes == true) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text("Can't clear from Home. Use the Courses tab."),
                ));
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share',
            onPressed: () => SharePlus.instance.share(
              ShareParams(text: 'Campus Buddy KICT, built in CSCI 4311 at IIUM.'),
            ),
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
        leading: Icon(Icons.link),
        title: Text('Campus links'),
        subtitle: Text('Websites, map, call, email, share'), // ‹ NEW
        trailing: Icon(Icons.chevron_right),
        onTap: () async {              // ‹ NEW
          await Navigator.push<bool>(  // ‹ NEW
            context,                   // ‹ NEW
            MaterialPageRoute(builder: (_) => LinksScreen()), // ‹ NEW
          );                           // ‹ NEW
        },                             // ‹ NEW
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
