import 'package:flutter/material.dart';

/// Week 6 exercise: a whole confirmation screen (not a popup) that answers
/// `true` when the user confirms and `false`/null when they do not.
class ClearFavouritesScreen extends StatelessWidget {
  const ClearFavouritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Clear favourites')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.star_outline, size: 72),
            const SizedBox(height: 16),
            Text(
              'Are you sure?',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'This removes the star from every course. The courses '
              'themselves stay in your timetable.',
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Yes, clear all favourites'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No, keep them'),
            ),
          ],
        ),
      ),
    );
  }
}
