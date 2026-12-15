import 'dart:io';
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/link_opener.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class LinkItem {
  final String title, subtitle;
  final IconData icon;
  final String uri;
  const LinkItem(this.title, this.subtitle, this.icon, this.uri);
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
  // Homework Task 1: CELPAD link
  LinkItem(
    'CELPAD',
    'Centre for Languages & Pre-University',
    Icons.translate,
    'https://www.iium.edu.my/celpad',
  ),
];

class LinksScreen extends StatefulWidget {
  const LinksScreen({super.key});

  @override
  State<LinksScreen> createState() => _LinksScreenState();
}

class _LinksScreenState extends State<LinksScreen> {
  // Homework Task 2: Screen state for in-app vs external browser
  bool _openInApp = false;

  Future<void> _open(
    BuildContext context,
    String uri, {
    bool isWebsite = false,
  }) async {
    final mode = (isWebsite && _openInApp)
        ? LaunchMode.inAppBrowserView
        : LaunchMode.externalApplication;

    final ok = await LinkOpener.open(uri, mode: mode);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot open $uri on this device')),
      );
    }
  }

  void _callHotline(BuildContext context) =>
      _open(context, 'tel:+60361964000');

  // Homework Task 3: Replace with your actual KICT programme advisor's email
  void _emailAdvisor(BuildContext context) => _open(
        context,
        'mailto:advisor@iium.edu.my'
        '?subject=Advising%20session%20(2316589)'
        '&body=Assalamualaikum%2C%20my%20matric%20number%20is%202316589.%20'
        'I%20would%20like%20to%20book%20an%20advising%20slot.',
      );

  void _openGombakMap(BuildContext context) => _open(
        context,
        Platform.isAndroid
            ? 'geo:3.0717,101.7182?q=IIUM+Gombak+Campus'
            : 'https://maps.apple.com/?q=IIUM+Gombak+Campus&ll=3.0717,101.7182',
      );

  // Homework Task 1: Kuantan campus map entry
  void _openKuantanMap(BuildContext context) => _open(
        context,
        Platform.isAndroid
            ? 'geo:3.8426,103.3028?q=IIUM+Kuantan+Campus'
            : 'https://maps.apple.com/?q=IIUM+Kuantan+Campus&ll=3.8426,103.3028',
      );

  void _share(BuildContext context) => SharePlus.instance.share(
        ShareParams(text: 'Campus Buddy KICT built in CSCI 4311 at IIUM.'),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus links')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // Homework Task 2: "Open in-app" switch at top of links page
          SwitchListTile(
            title: const Text('Open in-app'),
            subtitle: Text(
              _openInApp
                  ? 'Websites open inside the app browser view'
                  : 'Websites open in external browser',
            ),
            value: _openInApp,
            onChanged: (value) => setState(() => _openInApp = value),
          ),
          const Divider(),
          ..._links.map(
            (l) => Card(
              child: ListTile(
                leading: Icon(l.icon),
                title: Text(l.title),
                subtitle: Text(l.subtitle),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => _open(context, l.uri, isWebsite: true),
              ),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('Campus map (Gombak)'),
            subtitle: const Text('IIUM Gombak on Google Maps'),
            onTap: () => _openGombakMap(context),
          ),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('View offline map'),
            subtitle: const Text('Pinch to zoom IIUM Gombak map'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MapViewerScreen()),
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
            subtitle: const Text('Prefilled subject & body with matric no.'),
            onTap: () => _emailAdvisor(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.share),
            title: const Text('Share Campus Buddy KICT'),
            onTap: () => _share(context),
          ),
        ],
      ),
    );
  }
}

class MapViewerScreen extends StatefulWidget {
  const MapViewerScreen({super.key});

  @override
  State<MapViewerScreen> createState() => _MapViewerScreenState();
}

class _MapViewerScreenState extends State<MapViewerScreen> {
  Key _viewerKey = UniqueKey();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus map'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.tonal(
              onPressed: () => setState(() => _viewerKey = UniqueKey()),
              child: const Text('Reset zoom'),
            ),
          ),
        ],
      ),
      body: InteractiveViewer(
        key: _viewerKey,
        maxScale: 5,
        child: Center(child: Image.asset('assets/campus_map.png')),
      ),
    );
  }
}