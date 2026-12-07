import 'package:flutter/material.dart';

/// Week 9: pinch-zoom and pan with InteractiveViewer.
///
/// The map is a simple drawn schematic (no image asset needed). To use a real
/// picture instead, replace [_SchematicMap] with
/// `Image.asset('assets/campus_map.png')` and list it under `assets:` in
/// pubspec.yaml.
class CampusMapScreen extends StatelessWidget {
  const CampusMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus map')),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text('Pinch to zoom, drag to pan'),
          ),
          Expanded(
            child: ClipRect(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: const _SchematicMap(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SchematicMap extends StatelessWidget {
  const _SchematicMap();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget building(String label, IconData icon, Color color) => Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: scheme.outline),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 28),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11)),
            ],
          ),
        );

    return Container(
      color: Colors.green.shade50,
      child: Stack(
        children: [
          // A road across the middle.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: 0,
            child: Center(
              child: Container(height: 24, color: Colors.grey.shade400),
            ),
          ),
          Align(
            alignment: const Alignment(-0.7, -0.6),
            child: building('ICT Kulliyyah', Icons.computer,
                scheme.primaryContainer),
          ),
          Align(
            alignment: const Alignment(0.7, -0.6),
            child: building(
                'Library', Icons.local_library, scheme.secondaryContainer),
          ),
          Align(
            alignment: const Alignment(-0.6, 0.6),
            child: building(
                'Mosque', Icons.mosque, scheme.tertiaryContainer),
          ),
          Align(
            alignment: const Alignment(0.7, 0.6),
            child: building('Cafeteria', Icons.restaurant,
                Colors.orange.shade100),
          ),
        ],
      ),
    );
  }
}
