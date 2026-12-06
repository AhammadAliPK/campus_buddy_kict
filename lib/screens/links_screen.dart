import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:campus_buddy_kict/services/link_opener.dart';
import 'package:share_plus/share_plus.dart';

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
  LinkItem('KICT', 'Kulliyyah of ICT',
      Icons.computer, 'https://www.iium.edu.my/kict'),
  LinkItem('CELPAD', 'Centre for Languages & Pre-University',
      Icons.translate, 'https://centre.iium.edu.my/celpad'),
];

const _advisorEmail = 'your.advisor@iium.edu.my';
const _matricNo = '2XXXXXX';

class LinksScreen extends StatefulWidget {
  const LinksScreen({super.key});

  @override
  State<LinksScreen> createState() => _LinksScreenState();
}

class _LinksScreenState extends State<LinksScreen> {
  bool _openInApp = false;

  Future<void> _open(BuildContext context, String uri,
      {LaunchMode mode = LaunchMode.externalApplication}) async {
    final ok = await LinkOpener.open(uri, mode: mode);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot open $uri on this device')),
      );
    }
  }

  void _openWebsite(BuildContext context, String uri) => _open(
        context,
        uri,
        mode: _openInApp
            ? LaunchMode.inAppBrowserView
            : LaunchMode.externalApplication,
      );

  void _callHotline(BuildContext context) =>
      _open(context, 'tel:+60361964000');

  void _emailAdvisor(BuildContext context) {
    final subject = Uri.encodeComponent('Advising session');
    final body = Uri.encodeComponent(
        'Assalamualaikum, I am $_matricNo and I would like to book a slot.');
    _open(context, 'mailto:$_advisorEmail?subject=$subject&body=$body');
  }

  void _openMap(BuildContext context, String latLng, String query) => _open(
        context,
        Platform.isAndroid
            ? 'geo:$latLng?q=$query'
            : 'https://maps.apple.com/?q=$query&ll=$latLng',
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
            secondary: const Icon(Icons.open_in_browser),
            title: const Text('Open in-app'),
            subtitle: Text(_openInApp
                ? 'Websites open inside the app'
                : 'Websites open in your browser'),
            value: _openInApp,
            onChanged: (v) => setState(() => _openInApp = v),
          ),
          const Divider(),
          ..._links.map((l) => Card(
                child: ListTile(
                  leading: Icon(l.icon),
                  title: Text(l.title),
                  subtitle: Text(l.subtitle),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => _openWebsite(context, l.uri),
                ),
              )),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('Campus map'),
            subtitle: const Text('IIUM Gombak on Google Maps'),
            onTap: () => _openMap(
                context, '3.0717,101.7182', 'IIUM+Gombak+Campus'),
          ),
          ListTile(                                               // ← NEW (Step 8)
            leading: const Icon(Icons.map_outlined),
            title: const Text('View offline map'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MapViewerScreen()),
              );
            },
          ),                                                      // ← NEW (Step 8)
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('Kuantan campus map'),
            subtitle: const Text('IIUM Kuantan, Bandar Indera Mahkota'),
            onTap: () => _openMap(
                context, '3.8424,103.3009', 'IIUM+Kuantan+Campus'),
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


class MapViewerScreen extends StatelessWidget {
  const MapViewerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus map')),
      body: InteractiveViewer(
        maxScale: 5,
        child: Center(child: Image.asset('assets/campus_map.jpg')),
      ),
    );
  }
}