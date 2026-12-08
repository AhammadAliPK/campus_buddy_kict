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
    'Kuliyyah of ICT',
    Icons.computer,
    'https://www.iium.edu.my/kict',
  ),
  LinkItem(
    'CELPAD',
    'Language courses',
    Icons.translate,
    'https://centre.iium.edu.my/celpad',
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

  // Only websites follow the switch.
  void _openWebsite(String uri) => _open(
    uri,
    mode: _inApp ? LaunchMode.inAppBrowserView : LaunchMode.externalApplication,
  );

  void _openMap(String name, String coords) {
    final q = Uri.encodeComponent(name);
    _open(
      Platform.isAndroid
          ? 'geo:$coords?q=$q'
          : 'https://maps.apple.com/?q=$q&ll=$coords',
    );
  }

  void _emailAdvisor() {
    const email = 'advisor@iium.edu.my'; // your real advisor's address
    const matric = '1234567'; // your matric number
    final subject = Uri.encodeComponent('Advising session');
    final body = Uri.encodeComponent(
      'Assalamualaikum, I would like to book a slot. '
      'My matric number is $matric.',
    );
    _open('mailto:$email?subject=$subject&body=$body');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus links')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SwitchListTile(
            title: const Text('Open in-app'),
            value: _inApp,
            onChanged: (value) => setState(() => _inApp = value),
          ),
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
            title: const Text('Gombak campus map'),
            onTap: () => _openMap('IIUM Gombak Campus', '3.0717,101.7182'),
          ),
          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('Kuantan campus map'),
            onTap: () => _openMap('IIUM Kuantan Campus', '3.8267,103.2941'),
          ),
          ListTile(
            leading: const Icon(Icons.phone),
            title: const Text('Call university hotline'),
            subtitle: const Text('+60 3-6196 4000'),
            onTap: () => _open('tel:+60361964000'),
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
            onTap: () => SharePlus.instance.share(
              ShareParams(
                text: 'Campus Buddy KICT — built in CSCI 4311 at IIUM.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
