import 'dart:io';
import 'package:material_ui/material_ui.dart';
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
  LinkItem('KICT', 'Kuliyyah of ICT',
      Icons.computer, 'https://www.iium.edu.my/kict'),
  // Homework 1: CELPAD link
  LinkItem('CELPAD', 'Centre for Languages & Pre-University',
      Icons.translate, 'https://www.iium.edu.my/celpad'),
];

class LinksScreen extends StatefulWidget {
  const LinksScreen({super.key});

  @override
  State<LinksScreen> createState() => _LinksScreenState();
}

class _LinksScreenState extends State<LinksScreen> {
  // Homework 2: just screen state, nothing saved yet
  bool _inApp = false;

  // Websites follow the switch
  Future<void> _openWeb(String uri) => _open(
        uri,
        mode: _inApp
            ? LaunchMode.inAppBrowserView
            : LaunchMode.externalApplication,
      );

  // tel:, mailto:, geo: always go to their own app
  Future<void> _open(
    String uri, {
    LaunchMode mode = LaunchMode.externalApplication,
  }) async {
    final ok = await LinkOpener.open(uri, mode: mode);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot open $uri on this device')),
      );
    }
  }

  void _callHotline() => _open('tel:+60361964000');

  // Homework 3: personal advisor email, matric number in the body.
  // Spaces = %20, comma = %2C, ( = %28, ) = %29
  void _emailAdvisor() => _open(
      'mailto:asmarani@iium.edu.my?subject=Advising%20session'
      '&body=Assalamualaikum%20Dr.%2C%20I%20am%20Muhammad%20Syamil%20Jeffry'
      '%20%28matric%202311687%29.%20I%20would%20like%20to%20book%20a%20slot.');

  // One map helper for both campuses (Android geo:, iOS Apple Maps)
  void _openMap(String lat, String lng, String query) => _open(
      Platform.isAndroid
          ? 'geo:$lat,$lng?q=$query'
          : 'https://maps.apple.com/?q=$query&ll=$lat,$lng');

  void _share() => SharePlus.instance.share(
      ShareParams(text: 'Campus Buddy KICT, built in CSCI 4311 at IIUM.'));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus links')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // Homework 2: Open in-app switch at the top
          SwitchListTile(
            secondary: const Icon(Icons.open_in_browser),
            title: const Text('Open in-app'),
            subtitle: Text(_inApp
                ? 'Websites open inside the app'
                : 'Websites open in your browser'),
            value: _inApp,
            onChanged: (v) => setState(() => _inApp = v),
          ),
          const Divider(),
          ..._links.map((l) => Card(
                child: ListTile(
                  leading: Icon(l.icon),
                  title: Text(l.title),
                  subtitle: Text(l.subtitle),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => _openWeb(l.uri),
                ),
              )),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('Campus map (Gombak)'),
            subtitle: const Text('IIUM Gombak on Google Maps'),
            onTap: () =>
                _openMap('3.0717', '101.7182', 'IIUM+Gombak+Campus'),
          ),
          // Week 9 Step 8: opens the pinch-zoom map screen
          ListTile(
            leading: const Icon(Icons.zoom_in_map),
            title: const Text('View offline map'),
            subtitle: const Text('Pinch to zoom, no internet needed'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MapViewerScreen()),
              );
            },
          ),
          // Homework 1: Kuantan campus map
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text('Campus map (Kuantan)'),
            subtitle: const Text('IIUM Kuantan on Google Maps'),
            onTap: () =>
                _openMap('3.8445', '103.2995', 'IIUM+Kuantan+Campus'),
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
            subtitle: const Text('Prefilled subject & body'),
            onTap: _emailAdvisor,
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

// Week 9 Step 8: full-screen map you can pinch-zoom and drag
class MapViewerScreen extends StatelessWidget {
  const MapViewerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus map')),
      body: InteractiveViewer(
        maxScale: 5, // zoom up to 5x
        child: Center(child: Image.asset('assets/campus_map.png')),
      ),
    );
  }
}