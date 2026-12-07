import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:campus_buddy_kict/services/link_opener.dart';
import 'package:campus_buddy_kict/services/app_share.dart';

class LinkItem {
  final String title, subtitle;
  final IconData icon;
  final String uri;
  const LinkItem(this.title, this.subtitle, this.icon, this.uri);
}

const _links = [
  LinkItem('IIUM portal', 'Student portal & registration', Icons.school,
      'https://my.iium.edu.my'),
  LinkItem('IIUM website', 'News & announcements', Icons.public,
      'https://www.iium.edu.my'),
  LinkItem('Library', 'Find books & e-resources', Icons.local_library,
      'https://division.iium.edu.my/lib'),
  LinkItem('KICT', 'Kuliyyah of ICT', Icons.computer,
      'https://www.iium.edu.my/kict'),
  // Homework 1: CELPAD
  LinkItem('CELPAD', 'Centre for Languages & Pre-University',
      Icons.translate, 'https://centre.iium.edu.my/celpad'),
];

// Homework 3: personal advising mail
const _advisorEmail = 'advisor@iium.edu.my'; // ← put your advisor's address
const _matric = '2318982';

class LinksScreen extends StatefulWidget {
  const LinksScreen({super.key});

  @override
  State<LinksScreen> createState() => _LinksScreenState();
}

class _LinksScreenState extends State<LinksScreen> {
  // Homework 2: screen state only, nothing saved yet
  bool _openInApp = false;

  Future<void> _open(String uri,
      {LaunchMode mode = LaunchMode.externalApplication}) async {
    final ok = await LinkOpener.open(uri, mode: mode);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot open $uri on this device')),
      );
    }
  }

  // Websites follow the switch; map, phone and mail always open their apps.
  void _openWebsite(String uri) => _open(uri,
      mode: _openInApp
          ? LaunchMode.inAppBrowserView
          : LaunchMode.externalApplication);

  void _callHotline() => _open('tel:+60361964000');

  // Homework 3: spaces = %20, comma = %2C, opening bracket = %28, closing = %29
  void _emailAdvisor() => _open(
      'mailto:$_advisorEmail?subject=Advising%20session'
      '&body=Assalamualaikum%2C%20I%20am%20a%20student%20'
      '%28matric%20no.%20$_matric%29%20and%20I%20would%20like%20to%20'
      'book%20an%20advising%20slot.');

  void _openGombakMap() => _open(Platform.isAndroid
      ? 'geo:3.0717,101.7182?q=IIUM+Gombak+Campus'
      : 'https://maps.apple.com/?q=IIUM+Gombak+Campus&ll=3.0717,101.7182');

  // Homework 1: Kuantan campus (Bandar Indera Mahkota)
  void _openKuantanMap() => _open(Platform.isAndroid
      ? 'geo:3.8435,103.3037?q=IIUM+Kuantan+Campus+Indera+Mahkota'
      : 'https://maps.apple.com/?q=IIUM+Kuantan+Campus&ll=3.8435,103.3037');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus links')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // Homework 2: the switch at the top
          SwitchListTile(
            secondary: const Icon(Icons.open_in_browser),
            title: const Text('Open in-app'),
            subtitle: Text(_openInApp
                ? 'Websites open inside Campus Buddy'
                : 'Websites open in your browser'),
            value: _openInApp,
            onChanged: (v) => setState(() => _openInApp = v),
          ),
          ..._links.map((l) => Card(
                child: ListTile(
                  leading: Icon(l.icon),
                  title: Text(l.title),
                  subtitle: Text(l.subtitle),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => _openWebsite(l.uri),
                ),
              )),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('Campus map: Gombak'),
            subtitle: const Text('IIUM Gombak on the maps app'),
            onTap: _openGombakMap,
          ),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('Campus map: Kuantan'),
            subtitle: const Text('IIUM Kuantan, Bandar Indera Mahkota'),
            onTap: _openKuantanMap,
          ),
          ListTile(
            leading: const Icon(Icons.zoom_in_map),
            title: const Text('View offline map'),
            subtitle: const Text('Pinch to zoom, two fingers to move'),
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
            onTap: _callHotline,
          ),
          ListTile(
            leading: const Icon(Icons.mail),
            title: const Text('Email academic advisor'),
            subtitle: const Text('Prefilled subject & body with my matric'),
            onTap: _emailAdvisor,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.share),
            title: const Text('Share Campus Buddy KICT'),
            onTap: AppShare.shareApp,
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
      appBar: AppBar(title: const Text('Campus map')),
      body: InteractiveViewer(
        key: _viewerKey, // a new key = rebuilt from scratch = zoom reset
        maxScale: 5,
        child: Center(child: Image.asset('assets/campus_map.png')),
      ),
      floatingActionButton: FilledButton.icon(
        icon: const Icon(Icons.zoom_out_map),
        label: const Text('Reset zoom'),
        onPressed: () => setState(() => _viewerKey = UniqueKey()),
      ),
    );
  }
}
