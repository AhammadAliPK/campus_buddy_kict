import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:campus_buddy_kict/services/link_opener.dart';

class LinkItem {
  final String title;
  final String subtitle;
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
    'Kuliyyah of ICT',
    Icons.computer,
    'https://www.iium.edu.my/kict',
  ),
  LinkItem(
    'CELPAD',
    'Centre for Languages and Pre-University Academic Development',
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
  bool _inApp = false;

  Future<void> _open(
    BuildContext context,
    String uri, {
    bool allowInApp = true,
  }) async {
    final useInApp = _inApp && allowInApp && uri.startsWith('http');
    final ok = await LinkOpener.open(
      uri,
      mode: useInApp
          ? LaunchMode.inAppBrowserView
          : LaunchMode.externalApplication,
    );
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot open $uri on this device')),
      );
    }
  }

  void _openMap(
    BuildContext context, {
    required String label,
    required double latitude,
    required double longitude,
  }) {
    final encoded = Uri.encodeComponent(label);
    final isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final uri = isAndroid
        ? 'geo:$latitude,$longitude?q=$encoded'
        : 'https://maps.apple.com/?q=$encoded&ll=$latitude,$longitude';
    _open(context, uri, allowInApp: false);
  }

  void _callHotline(BuildContext context) =>
      _open(context, 'tel:+60361964000', allowInApp: false);

  void _emailAdvisor(BuildContext context) => _open(
        context,
        'mailto:advisor@iium.edu.my?subject=Advising%20session'
        '&body=Assalamualaikum%2C%20I%20would%20like%20to%20book%20a%20slot.'
        '%20My%20matric%20number%20is%20G251000.',
        allowInApp: false,
      );

  void _share() => SharePlus.instance.share(
        ShareParams(
          text: 'Campus Buddy KICT — built in CSCI 4311 at IIUM.',
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus links')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SwitchListTile(
            title: const Text('Open websites in-app'),
            subtitle: const Text(
              'On: in-app browser · Off: your normal browser',
            ),
            value: _inApp,
            onChanged: (value) => setState(() => _inApp = value),
          ),
          const Divider(),
          ..._links.map(
            (l) => Card(
              child: ListTile(
                leading: Icon(l.icon),
                title: Text(l.title),
                subtitle: Text(l.subtitle),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => _open(context, l.uri),
              ),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('Campus map (Gombak)'),
            subtitle: const Text('IIUM Gombak on Google Maps'),
            onTap: () => _openMap(
              context,
              label: 'IIUM Gombak Campus',
              latitude: 3.0717,
              longitude: 101.7182,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('Campus map (Kuantan)'),
            subtitle: const Text('IIUM Kuantan on Google Maps'),
            onTap: () => _openMap(
              context,
              label: 'IIUM Kuantan Campus',
              latitude: 3.8350,
              longitude: 103.2970,
            ),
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
            subtitle: const Text('Prefilled subject, body & matric number'),
            onTap: () => _emailAdvisor(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.image_outlined),
            title: const Text('View offline map'),
            subtitle: const Text('Pinch to zoom, drag to pan'),
            onTap: () {
              Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => const MapViewerScreen(),
                ),
              );
            },
          ),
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

/// Week 9: an offline map you can pinch-zoom and pan.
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
            errorBuilder: (context, error, stackTrace) => const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Campus map image not found.\n'
                'Add assets/campus_map.png and restart the app.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => setState(() => _viewerKey = UniqueKey()),
        icon: const Icon(Icons.center_focus_strong),
        label: const Text('Reset zoom'),
      ),
    );
  }
}
