import 'dart:io';

import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/link_opener.dart';
import 'package:share_plus/share_plus.dart';

/// One row of data: what to show, and where it goes.
class LinkItem {
  final String title, subtitle;
  final IconData icon;
  final String uri;
  const LinkItem(this.title, this.subtitle, this.icon, this.uri);
}

/// The website links are just DATA. Adding a 5th link = one more line here.
const _links = [
  LinkItem('IIUM portal', 'Student portal & registration',
      Icons.school, 'https://my.iium.edu.my'),
  LinkItem('IIUM website', 'News & announcements',
      Icons.public, 'https://www.iium.edu.my'),
  LinkItem('Library', 'Find books & e-resources',
      Icons.local_library, 'https://division.iium.edu.my/lib'),
  LinkItem('KICT', 'Kuliyyah of ICT',
      Icons.computer, 'https://www.iium.edu.my/kict'),
];

class LinksScreen extends StatelessWidget {
  const LinksScreen({super.key});

  /// Open any URI; if it fails, tell the user instead of crashing.
  Future<void> _open(BuildContext context, String uri) async {
    final ok = await LinkOpener.open(uri);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot open $uri on this device')),
      );
    }
  }

  /// tel: -> phone dialer
  void _callHotline(BuildContext context) =>
      _open(context, 'tel:+60361964000');

  /// mailto: -> mail app. Spaces are %20, comma is %2C (URL-encoding).
  void _emailAdvisor(BuildContext context) => _open(context,
      'mailto:advisor@iium.edu.my?subject=Advising%20session'
      '&body=Assalamualaikum%2C%20I%20would%20like%20to%20book%20a%20slot.');

  /// geo: works on Android only; iOS gets an Apple Maps https link.
  void _openMap(BuildContext context) => _open(
      context,
      Platform.isAndroid
          ? 'geo:3.0717,101.7182?q=IIUM+Gombak+Campus'
          : 'https://maps.apple.com/?q=IIUM+Gombak+Campus'
              '&ll=3.0717,101.7182');

  /// Opens the system share sheet.
  void _share(BuildContext context) => SharePlus.instance.share(
      ShareParams(text: 'Campus Buddy KICT — built in CSCI 4311 at IIUM.'));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus links')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // 1) Turn each LinkItem into a Card. The ... "spreads" the list in.
          ..._links.map((l) => Card(
                child: ListTile(
                  leading: Icon(l.icon),
                  title: Text(l.title),
                  subtitle: Text(l.subtitle),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => _open(context, l.uri),
                ),
              )),
          const Divider(),

          // 2) Device apps: map, dialer, mail
          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('Campus map'),
            subtitle: const Text('IIUM Gombak on Google Maps'),
            onTap: () => _openMap(context),
          ),
          // Week 9 — offline map with pinch-zoom
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('View offline map'),
            subtitle: const Text('Pinch to zoom'),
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
            subtitle: const Text('Prefilled subject & body'),
            onTap: () => _emailAdvisor(context),
          ),
          const Divider(),

          // 3) Share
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

/// Week 9 — pinch-zoom + two-finger pan, with a "Reset zoom" bonus button.
class MapViewerScreen extends StatefulWidget {
  const MapViewerScreen({super.key});

  @override
  State<MapViewerScreen> createState() => _MapViewerScreenState();
}

class _MapViewerScreenState extends State<MapViewerScreen> {
  Key _viewerKey = UniqueKey(); // new key = rebuilt from scratch = zoom reset

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus map')),
      body: InteractiveViewer(
        key: _viewerKey,
        maxScale: 5,
        child: Center(child: Image.asset('assets/campus_map.png')),
      ),
      floatingActionButton: FilledButton.icon(
        onPressed: () => setState(() => _viewerKey = UniqueKey()),
        icon: const Icon(Icons.zoom_out_map),
        label: const Text('Reset zoom'),
      ),
    );
  }
}