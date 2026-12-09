import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:campus_buddy_kict/services/link_opener.dart';
import 'package:campus_buddy_kict/services/share_helper.dart';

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
  // HW 7.1: CELPAD link
  LinkItem(
    'CELPAD',
    'Centre for Languages & Pre-University Academic Development',
    Icons.translate,
    'https://centre.iium.edu.my/celpad',
  ),
];

// HW 7.3: programme advisor + matric number.
const _advisorEmail = 'zainab_senan@iium.edu.my ';
const _matric = '2316530';

class LinksScreen extends StatefulWidget {
  const LinksScreen({super.key});

  @override
  State<LinksScreen> createState() => _LinksScreenState();
}

class _LinksScreenState extends State<LinksScreen> {
  // HW 7.2: "Open in-app" switch — screen state, nothing saved.
  bool _openInApp = false;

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

  void _openWebsite(String uri) => _open(
    uri,
    mode: _openInApp
        ? LaunchMode.inAppBrowserView
        : LaunchMode.externalApplication,
  );

  void _callHotline() => _open('tel:+60361964000');

  void _emailAdvisor() {
    final uri = Uri(
      scheme: 'mailto',
      path: _advisorEmail,
      query: _encodeQuery({
        'subject': 'Advising session - $_matric',
        'body':
            'Assalamualaikum, I am Farah Syamimi binti Kharuddin '
            '(matric no. $_matric). I would like to book an advising slot.',
      }),
    );
    _open(uri.toString());
  }

  String _encodeQuery(Map<String, String> params) => params.entries
      .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
      .join('&');

  void _openGombakMap() => _open(
    Platform.isAndroid
        ? 'geo:3.0717,101.7182?q=IIUM+Gombak+Campus'
        : 'https://maps.apple.com/?q=IIUM+Gombak+Campus&ll=3.0717,101.7182',
  );

  // HW 7.1: Kuantan campus
  void _openKuantanMap() => _open(
    Platform.isAndroid
        ? 'geo:3.8433,103.3037?q=IIUM+Kuantan+Campus'
        : 'https://maps.apple.com/?q=IIUM+Kuantan+Campus&ll=3.8433,103.3037',
  );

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
            subtitle: Text(
              _openInApp
                  ? 'Websites open inside Campus Buddy'
                  : 'Websites open in your browser',
            ),
            value: _openInApp,
            onChanged: (v) => setState(() => _openInApp = v),
          ),
          const Divider(),
          ..._links.map(
            (l) => Card(
              child: ListTile(
                leading: Icon(l.icon),
                title: Text(l.title),
                subtitle: Text(l.subtitle),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => _openWebsite(l.uri),
              ),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('Campus map'),
            subtitle: const Text('IIUM Gombak on Google Maps'),
            onTap: _openGombakMap,
          ),
          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('Kuantan campus map'),
            subtitle: const Text('IIUM Kuantan, Bandar Indera Mahkota'),
            onTap: _openKuantanMap,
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
            subtitle: const Text('Prefilled subject & body with my matric no.'),
            onTap: _emailAdvisor,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.share),
            title: const Text('Share Campus Buddy KICT'),
            onTap: shareCampusBuddy,
          ),
        ],
      ),
    );
  }
}
