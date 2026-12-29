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
  LinkItem('IIUM portal', 'Student portal & registration',
    Icons.school, 'https://my.iium.edu.my'),
  LinkItem('IIUM website', 'News & announcements',
    Icons.public, 'https://www.iium.edu.my'),
  LinkItem('Library', 'Find books & e-resources',
    Icons.local_library, 'https://division.iium.edu.my/lib'),
  LinkItem('KICT', 'Kuliyyah of ICT',
    Icons.computer, 'https://www.iium.edu.my/kict'),
  LinkItem('CELPAD', 'Centre for Languages and Pre-University Academic Development',
    Icons.language, 'https://centre.iium.edu.my/celpad/',
  ),
];

class LinksScreen extends StatefulWidget {
  const LinksScreen({super.key});

  @override
  State<LinksScreen> createState() => _LinksScreenState();
}

class MapViewerScreen extends StatelessWidget { // <- ADD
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

class _LinksScreenState extends State<LinksScreen> {
  bool _openInApp = false;

  Future<void> _open(BuildContext context, String uri) async {
    final isWebsite = uri.startsWith('http');

    final mode = isWebsite && _openInApp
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

  void _emailAdvisor(BuildContext context) {
    final emailUri = Uri(
      scheme: 'mailto',
      path: 'ahammad.ali@live.iium.edu.my',
      queryParameters: {
        'subject': 'Advising Session',
        'body':
            'Assalamualaikum,\n\n'
            'My name is Nur Lisa Ashiqeen. '
            'My matric number is 2020090123.\n\n'
            'I would like to book an advising session.\n\n'
            'Thank you.',
      },
    );
    _open(context, emailUri.toString());
  }
  
  void _openMap(BuildContext context) => _open(
    context,
    Platform.isAndroid // ← NEW
      ? 'geo:3.0717,101.7182?q=IIUM+Gombak+Campus'
      : 'https://maps.apple.com/?q=IIUM+Gombak+Campus'
        '&ll=3.0717,101.7182');

  // NEW: Kuantan Campus Map
  void _openKuantanMap(BuildContext context) => _open(
    context,
    Platform.isAndroid
      ? 'geo:3.84618,103.30821?q=IIUM+Kuantan+Campus'
      : 'https://maps.apple.com/?q=IIUM+Kuantan+Campus'
        '&ll=3.84618,103.30821',
  );

  void _share(BuildContext context) => SharePlus.instance.share(
    ShareParams(text: 'Campus Buddy KICT — built in CSCI 4311 at IIUM.'));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus links')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SwitchListTile(
            title: const Text('Open in-app'),
            subtitle: Text(
              _openInApp
                  ? 'Websites open inside the app'
                  : 'Websites open in an external browser',
            ),
            value: _openInApp,
            onChanged: (value) {
              setState(() {
                _openInApp = value;
              });
            },
          ),
          const Divider(),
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
        ListTile(
          leading: const Icon(Icons.map),
          title: const Text('Campus map'),
          subtitle: const Text('IIUM Gombak on Google Maps'),
          onTap: () => _openMap(context),
        ),
        ListTile( // <- ADD
          leading: const Icon(Icons.map_outlined),
          title: const Text('View offline map'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MapViewerScreen()),
              );
            },
        ), // <- ADD
        // NEW: Kuantan Campus
        ListTile(
          leading: const Icon(Icons.location_on),
          title: const Text('Kuantan Campus Map'),
          subtitle: const Text('IIUM Kuantan, Pahang'),
          onTap: () => _openKuantanMap(context),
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
          onTap: () => _share(context),
        ),
      ],
    ),
  );
  }
}