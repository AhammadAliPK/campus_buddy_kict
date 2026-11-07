import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/screens/clear_favourites_confirmation_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _clearFavouritesFromHome(BuildContext context) async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => const ClearFavouritesConfirmationScreen(),
      ),
    );
    if (confirmed != true || !context.mounted) return;

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const _FavouritesStateExplanationScreen(),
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
              subtitle: Text('Arrives in Week 8'),
              trailing: Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (context) => Scaffold(
                    appBar: AppBar(title: const Text('Prayer times')),
                    body: const Center(child: Text('Coming in Week 8')),
                  ),
                ),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.link),
              title: Text('Campus links'),
              subtitle: Text('Arrives in Week 7'),
              trailing: Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (context) => Scaffold(
                    appBar: AppBar(title: const Text('Campus links')),
                    body: const Center(child: Text('Coming in Week 7')),
                  ),
                ),
              ),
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
          Center(
            child: OutlinedButton.icon(
              onPressed: () => _clearFavouritesFromHome(context),
              icon: const Icon(Icons.star_border),
              label: const Text('Clear all favourites'),
            ),
          ),
        ],
      ),
    );
  }
}

class _FavouritesStateExplanationScreen extends StatelessWidget {
  const _FavouritesStateExplanationScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favourites')),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Home cannot clear favourites because they are stored in the '
          'Courses screen’s local state. Home has no direct access to that '
          'state. Use state management to allow both screens share the same data. '
        ),
      ),
    );
  }
}
