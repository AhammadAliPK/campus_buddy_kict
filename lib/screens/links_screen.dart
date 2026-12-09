import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';

import 'package:campus_buddy_kict/services/link_opener.dart';

class LinkItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final String uri;

  const LinkItem(this.title, this.subtitle, this.icon, this.uri);
}

class LinksScreen extends StatefulWidget {
  const LinksScreen({super.key});

  @override
  State<LinksScreen> createState() => _LinksScreenState();
}

class _LinksScreenState extends State<LinksScreen> {
  bool _openInApp = false;

  static const List<LinkItem> _links = [
    LinkItem(
      'IIUM Portal',
      'Student portal and registration',
      Icons.school,
      'https://my.iium.edu.my',
    ),
    LinkItem(
      'IIUM Website',
      'News and announcements',
      Icons.public,
      'https://www.iium.edu.my',
    ),
    LinkItem(
      'Library',
      'Books and electronic resources',
      Icons.local_library,
      'https://division.iium.edu.my/lib',
    ),
    LinkItem(
      'KICT',
      'Kuliyyah of ICT',
      Icons.computer,
      'https://www.iium.edu.my/kict',
    ),
    LinkItem(
      'CELPAD',
      'Centre for Languages and Pre-University Academic Development',
      Icons.language,
      'https://www.iium.edu.my/kulliyyah/celpad',
    ),
  ];

  Future<void> _open(
    BuildContext context,
    String uri, {
    bool website = false,
  }) async {
    final mode = website && _openInApp
        ? LaunchMode.inAppBrowserView
        : LaunchMode.externalApplication;

    final ok = await LinkOpener.open(uri, mode: mode);

    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot open $uri on this device')),
      );
    }
  }

  Future<void> _openMap(
    BuildContext context, {
    required double latitude,
    required double longitude,
    required String campus,
  }) async {
    final uri = Platform.isAndroid
        ? 'geo:$latitude,$longitude?q=$campus'
        : 'https://maps.apple.com/?q=$campus'
              '&ll=$latitude,$longitude';

    await _open(context, uri);
  }

  Future<void> _callHotline(BuildContext context) async {
    await _open(context, 'tel:+60361964000');
  }

  Future<void> _emailAdvisor(BuildContext context) async {
    const uri =
        'mailto:aliahammadpk@gmail.com'
        '?subject=Academic%20Advising%20Session'
        '&body=Assalamualaikum%2C%0A%0A'
        'I%20am%20a%20student%20with%20matric%20number%202325825.%20'
        'I%20would%20like%20to%20request%20an%20academic%20advising%20session.'
        '%0A%0AThank%20you.';

    await _open(context, uri);
  }

  Future<void> _share() async {
    await SharePlus.instance.share(
      ShareParams(text: 'Campus Buddy KICT — built in CSCI 4311 at IIUM.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Links'),
        actions: [IconButton(icon: const Icon(Icons.share), onPressed: _share)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.open_in_browser),
            title: const Text('Open in-app'),
            subtitle: Text(
              _openInApp
                  ? 'Websites open inside the app'
                  : 'Websites open in external browser',
            ),
            value: _openInApp,
            onChanged: (value) {
              setState(() {
                _openInApp = value;
              });
            },
          ),

          const Divider(),

          ..._links.map(
            (link) => Card(
              child: ListTile(
                leading: Icon(link.icon),
                title: Text(link.title),
                subtitle: Text(link.subtitle),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => _open(context, link.uri, website: true),
              ),
            ),
          ),

          const Divider(),

          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('IIUM Gombak Campus Map'),
            subtitle: const Text('Gombak, Selangor'),
            onTap: () => _openMap(
              context,
              latitude: 3.0717,
              longitude: 101.7182,
              campus: 'IIUM+Gombak+Campus',
            ),
          ),

          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('IIUM Kuantan Campus Map'),
            subtitle: const Text('Indera Mahkota, Kuantan'),
            onTap: () => _openMap(
              context,
              latitude: 3.846169,
              longitude: 103.305714,
              campus: 'IIUM+Kuantan+Campus',
            ),
          ),

          // Week 9: Open the offline campus map viewer.
          ListTile(
            leading: const Icon(Icons.zoom_in),
            title: const Text('View offline map'),
            subtitle: const Text('Pinch to zoom and pan'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MapViewerScreen()),
              );
            },
          ),

          const Divider(),

          ListTile(
            leading: const Icon(Icons.phone),
            title: const Text('Call University Hotline'),
            subtitle: const Text('+60 3-6196 4000'),
            onTap: () => _callHotline(context),
          ),

          ListTile(
            leading: const Icon(Icons.mail),
            title: const Text('Email Academic Advisor'),
            subtitle: const Text('Prefilled email and matric number'),
            onTap: () => _emailAdvisor(context),
          ),

          const Divider(),

          ListTile(
            leading: const Icon(Icons.share),
            title: const Text('Share Campus Buddy KICT'),
            onTap: _share,
          ),
        ],
      ),
    );
  }
}

// Week 9: Interactive offline campus map.
class MapViewerScreen extends StatefulWidget {
  const MapViewerScreen({super.key});

  @override
  State<MapViewerScreen> createState() => _MapViewerScreenState();
}

class _MapViewerScreenState extends State<MapViewerScreen> {
  int _resetKey = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus Map')),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              key: ValueKey(_resetKey),
              maxScale: 5,
              minScale: 1,
              child: Center(child: Image.asset('assets/campus_map.png')),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: () {
                setState(() {
                  _resetKey++;
                });
              },
              icon: const Icon(Icons.zoom_out_map),
              label: const Text('Reset zoom'),
            ),
          ),
        ],
      ),
    );
  }
}
