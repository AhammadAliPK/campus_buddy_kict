import 'package:flutter/foundation.dart';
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
  LinkItem(
    'CELPAD',
    'Centre for Languages & Pre-University Academic Development',
    Icons.translate,
    'https://centre.iium.edu.my/celpad',
  ),
];

void shareApp() => SharePlus.instance.share(
  ShareParams(text: 'Campus Buddy KICT -- built in CSCI 4311 at IIUM.'),
);

class LinksScreen extends StatefulWidget {
  const LinksScreen({super.key});

  @override
  State<LinksScreen> createState() => _LinksScreenState();
}

class _LinksScreenState extends State<LinksScreen> {
  bool _inApp = false;

  Future<void> _open(BuildContext context, String uri) async {
    final ok = await LinkOpener.open(uri);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot open $uri on this device')),
      );
    }
  }

  Future<void> _openWebsite(BuildContext context, String uri) async {
    final ok = await LinkOpener.open(
      uri,
      mode: _inApp
          ? LaunchMode.inAppBrowserView
          : LaunchMode.externalApplication,
    );
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot open $uri on this device')),
      );
    }
  }

  void _callHotline(BuildContext context) => _open(context, 'tel:+60361964000');

  void _emailAdvisor(BuildContext context) => _open(
    context,
    'mailto:advisor@iium.edu.my?subject=Advising%20session'
    '&body=Assalamualaikum%2C%20I%20would%20like%20to%20book%20a%20slot.',
  );

  void _openMap(BuildContext context, String ll, String query) => _open(
    context,
    defaultTargetPlatform == TargetPlatform.android && !kIsWeb
        ? 'geo:$ll?q=$query'
        : 'https://maps.apple.com/?q=$query&ll=$ll',
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus links')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.web),
            title: const Text('Open in-app'),
            subtitle: Text(
              _inApp
                  ? 'Websites open inside the app'
                  : 'Websites open in your browser',
            ),
            value: _inApp,
            onChanged: (v) => setState(() => _inApp = v),
          ),
          ..._links.map(
            (l) => Card(
              child: ListTile(
                leading: Icon(l.icon),
                title: Text(l.title),
                subtitle: Text(l.subtitle),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => _openWebsite(context, l.uri),
              ),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('Gombak campus map'),
            subtitle: const Text('IIUM Gombak on Google Maps'),
            onTap: () =>
                _openMap(context, '3.0717,101.7182', 'IIUM+Gombak+Campus'),
          ),
          ListTile(
            leading: const Icon(Icons.zoom_in_map),
            title: const Text('View offline map'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MapViewerScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('Kuantan campus map'),
            subtitle: const Text('IIUM Indera Mahkota, Kuantan'),
            onTap: () =>
                _openMap(context, '3.8415,103.3023', 'IIUM+Kuantan+Campus'),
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
            onTap: shareApp,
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
        key: _viewerKey,
        maxScale: 5,
        child: Center(
          child: Image.asset(
            'assets/campus_map.png',
            errorBuilder: (context, error, stack) => const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No map yet -- save a Google Maps screenshot of IIUM Gombak '
                'as assets/campus_map.png, then restart the app.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => setState(() => _viewerKey = UniqueKey()),
        icon: const Icon(Icons.zoom_out_map),
        label: const Text('Reset zoom'),
      ),
    );
  }
}
