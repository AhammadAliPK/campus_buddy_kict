
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/link_opener.dart';
import 'package:share_plus/share_plus.dart';

class LinkItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final String uri;

  const LinkItem(
    this.title,
    this.subtitle,
    this.icon,
    this.uri,
  );
}

const _links = [
  LinkItem(
    'IIUM portal',
    'Student portal & registration',
    Icons.school,
    'https://my.iium.edu.my',
  ),
  LinkItem(
    'IIUM website',
    'News & announcements',
    Icons.public,
    'https://www.iium.edu.my',
  ),
  LinkItem(
    'Library',
    'Find books & e-resources',
    Icons.local_library,
    'https://division.iium.edu.my/lib',
  ),
  LinkItem(
    'KICT',
    'Kulliyyah of ICT',
    Icons.computer,
    'https://www.iium.edu.my/kict',
  ),
  LinkItem(
    'CELPAD',
    'Centre for Languages and Pre-University Academic Development',
    Icons.language,
    'https://centre.iium.edu.my/celpad/',
  ),
];


  class LinksScreen extends StatefulWidget {
    const LinksScreen({super.key});

    @override
    State<LinksScreen> createState() => _LinksScreenState();
  }

  class _LinksScreenState extends State<LinksScreen> {
    bool _openInApp = false;

  
  Future<void> _open(
    BuildContext context,
    String uri,
  ) async {
    final ok = await LinkOpener.open(
      uri,
      inApp: _openInApp,
    );

    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cannot open $uri on this device',
          ),
        ),
      );
    }
  }

  void _callHotline(BuildContext context) {
    _open(context, 'tel:+60361964000');
  }

  
  void _emailAdvisor(BuildContext context) {
    final emailUri = Uri(
      scheme: 'mailto',
      path: 'siti_asma@iium.edu.my',
      query: Uri(queryParameters: {
        'subject': 'Academic Advising Session',
        'body': 'Assalamualaikum,\n\n'
            'I would like to request an academic advising session.\n\n'
            'Name: Syarifah Noraqielah\n'
            'Matric No: 2310400\n\n'
            'Thank you.',
      }).query,
    );

    _open(context, emailUri.toString());
  }

  void _openMap(BuildContext context) {
    _open(
      context,
      Platform.isAndroid
          ? 'geo:3.0717,101.7182?q=IIUM+Gombak+Campus'
          : 'https://maps.apple.com/'
              '?q=IIUM+Gombak+Campus'
              '&ll=3.0717,101.7182',
    );
  }

  void _share() {
    SharePlus.instance.share(
      ShareParams(
        text: 'Campus Buddy KICT — built in CSCI 4311 at IIUM.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus links'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
        SwitchListTile(
          title: const Text('Open in-app'),
          subtitle: const Text(
            'Open website links inside Campus Buddy KICT',
          ),
          secondary: const Icon(Icons.open_in_browser),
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
                onTap: () => _open(context, link.uri),
              ),
            ),
          ),

          const Divider(),

          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('Campus map'),
            subtitle: const Text('IIUM Gombak on Google Maps'),
            onTap: () => _openMap(context),
          ),

          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('IIUM Kuantan Campus'),
            subtitle: const Text('Jalan Sultan Ahmad Shah, Kuantan'),
            onTap: () => _open(
              context,
              Platform.isAndroid
                  ? 'geo:3.84618,103.30821?q=IIUM+Kuantan+Campus'
                  : 'https://www.google.com/maps/search/?api=1'
                    '&query=IIUM+Kuantan+Campus',
            ),
          ),

          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('View offline map'),
            subtitle: const Text('IIUM Gombak campus'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MapViewerScreen(),
                ),
              );
            },
          ),

          ListTile(
            leading: const Icon(Icons.phone),
            title: const Text('Call university hotline'),
            subtitle: const Text('+60 3-6196 4000'),
            onTap: () => _callHotline(context),
          ),

          ListTile(
            leading: const Icon(Icons.mail),
            title: const Text('Email academic advisor'),
            subtitle: const Text('Prefilled subject & body'),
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

// Week 9: Offline campus map viewer
class MapViewerScreen extends StatefulWidget {
  const MapViewerScreen({super.key});

  @override
  State<MapViewerScreen> createState() =>
      _MapViewerScreenState();
}

class _MapViewerScreenState extends State<MapViewerScreen> {
  Key _viewerKey = UniqueKey();

  void _resetZoom() {
    setState(() {
      _viewerKey = UniqueKey();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus map'),
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'Pinch to zoom and drag to explore the map',
              textAlign: TextAlign.center,
            ),
          ),

          Expanded(
            child: InteractiveViewer(
              key: _viewerKey,
              minScale: 1,
              maxScale: 5,
              child: Center(
                child: Image.asset(
                  'assets/campus_map.png',
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: _resetZoom,
              icon: const Icon(Icons.refresh),
              label: const Text('Reset zoom'),
            ),
          ),
        ],
      ),
    );
  }
}
