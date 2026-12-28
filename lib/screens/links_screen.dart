import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:campus_buddy_kict/services/link_opener.dart';
import 'package:campus_buddy_kict/services/share_service.dart';

class LinkItem {
  final String title, subtitle;
  final IconData icon;
  final String uri;

  const LinkItem(this.title, this.subtitle, this.icon, this.uri);
}

// Replace the address with your own programme advisor's email.
const _advisorEmail = 'advisor@iium.edu.my';
const _matricNo = '2314889';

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
    'Kuliyyah of ICT',
    Icons.computer,
    'https://www.iium.edu.my/kict',
  ),
  LinkItem(
    'CELPAD',
    'Languages & pre-university studies',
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
  bool _openInApp = false;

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

  void _callHotline(BuildContext context) => _open(context, 'tel:+60361964000');

  // The body is URL-encoded: %20 is a space, %2C is a comma, %0A is a newline.
  void _emailAdvisor(BuildContext context) => _open(
    context,
    'mailto:$_advisorEmail'
    '?subject=Advising%20session%20-%20Matric%20$_matricNo'
    '&body=Assalamualaikum%2C%20I%20would%20like%20to%20book%20an'
    '%20advising%20session.%0A'
    'My%20matric%20number%20is%20$_matricNo.%0AThank%20you.',
  );

  void _openGombakMap(BuildContext context) => _open(
    context,
    Platform.isAndroid
        ? 'geo:3.0717,101.7182?q=IIUM+Gombak+Campus'
        : 'https://maps.apple.com/?q=IIUM+Gombak+Campus'
              '&ll=3.0717,101.7182',
  );

  void _openKuantanMap(BuildContext context) => _open(
    context,
    Platform.isAndroid
        ? 'geo:3.8462,103.3057?q=IIUM+Kuantan+Campus'
        : 'https://maps.apple.com/?q=IIUM+Kuantan+Campus'
              '&ll=3.8462,103.3057',
  );

  void _share() => ShareService.shareApp(context);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus links')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.travel_explore),
              title: const Text('Open websites in-app'),
              subtitle: const Text(
                'Use the in-app browser instead of an external app',
              ),
              value: _openInApp,
              onChanged: (value) {
                setState(() {
                  _openInApp = value;
                });
              },
            ),
          ),

          _sectionTitle(context, 'Websites'),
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

          _sectionTitle(context, 'Actions'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.phone),
              title: const Text('Call KICT hotline'),
              subtitle: const Text('+603-6196 4000'),
              trailing: const Icon(Icons.call),
              onTap: () => _callHotline(context),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.email),
              title: const Text('Email advisor'),
              subtitle: const Text('Book an advising session'),
              trailing: const Icon(Icons.send),
              onTap: () => _emailAdvisor(context),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.map),
              title: const Text('Gombak campus map'),
              subtitle: const Text('Open IIUM Gombak in maps'),
              trailing: const Icon(Icons.directions),
              onTap: () => _openGombakMap(context),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.map_outlined),
              title: const Text('Kuantan campus map'),
              subtitle: const Text('Open IIUM Kuantan in maps'),
              trailing: const Icon(Icons.directions),
              onTap: () => _openKuantanMap(context),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.map_outlined),
              title: const Text('View offline map'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MapViewerScreen()),
                );
              },
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.share),
              title: const Text('Share Campus Buddy'),
              subtitle: const Text('Tell a friend about the app'),
              trailing: const Icon(Icons.share),
              onTap: _share,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 4),
      child: Text(title, style: Theme.of(context).textTheme.titleSmall),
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
