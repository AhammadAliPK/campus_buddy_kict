import 'package:flutter/material.dart';

class LinksScreen extends StatelessWidget {
  const LinksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus links')),
      body: ListView(
        children: [
          const ListTile(
            leading: Icon(Icons.map),
            title: Text('Campus map'),
            subtitle: Text('IIUM Gombak'),
          ),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('View offline map'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MapViewerScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
}

class MapViewerScreen extends StatelessWidget {
  const MapViewerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus map')),
      body: InteractiveViewer(
        maxScale: 5,
        child: Center(child: Image.asset('assets/campus_map.png')),
      ),
    );
  }
}
