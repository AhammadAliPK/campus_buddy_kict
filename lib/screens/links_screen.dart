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

class LinksScreen extends StatefulWidget {
  const LinksScreen({super.key});

  @override
  State<LinksScreen> createState() => _LinksScreenState();
}

class _LinksScreenState extends State<LinksScreen> {
  bool _openInApp = false;

  static const List<LinkItem> _links = [
    LinkItem(
      'IIUM Portal',
      'Student portal & registration',
      Icons.school,
      'https://my.iium.edu.my',
    ),
    LinkItem(
      'IIUM Website',
      'News & announcements',
      Icons.public,
      'https://www.iium.edu.my',
    ),
    LinkItem(
      'Library',
      'Find books & e-resources',
      Icons.local_library,
      'https://division.iium.edu.my',
    ),
    LinkItem(
      'KICT',
      'Kuliyyah of ICT',
      Icons.computer,
      'https://www.iium.edu.my/kict',
    ),
    // Homework Asg 5 to add kuantan campus and celpad links
    LinkItem(
      'IIUM Kuantan Campus',
      'Campus location on map',
      Icons.map,
      'geo:3.84345, 103.30389?q=IIUM+Kuantan+Campus',
    ),
    LinkItem(
      'CELPAD',
      'Centre for Languages and Pre-University Academic Development',
      Icons.language,
      'https://centre.iium.edu.my/celpad/',
    ),
  ];

  Future<void> _open(BuildContext context, String uriString) async {
    final uri = Uri.parse(uriString);

    final isWebsite = uri.scheme == 'http' || uri.scheme == 'https';

    final mode = isWebsite && _openInApp
        ? LaunchMode.inAppBrowserView
        : LaunchMode.externalApplication;

    final ok = await LinkOpener.open(uriString, mode: mode);

    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot open $uri on this device')),
      );
    }
  }

  void _callHotline(BuildContext context) => _open(context, 'tel:+60361964000');

  void _emailAdvisor(BuildContext context) => _open(
    context,
    'mailto:nadhrah@iium.edu.my?subject=Advising%20session'
    '&body=Assalammualaikum%2C%20I%20would%20like%20to%20book%20a%20slot.'
    '%20My%20matric%20number%20is%202316604.',
  );

  void _openMap(BuildContext context) => _open(
    context,
    Platform.isAndroid
        ? 'geo:3.0717,101.7182?q=IIUM+Gombak+Campus'
        : 'https://maps.apple.com/?q=IIUM+Gombak+Campus&ll=3.0717,101.7182',
  );

  void _share(BuildContext context) {
    SharePlus.instance.share(
      ShareParams(text: 'Campus Buddy KICT - built in CSCI 4311 at IIUM.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus Links')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SwitchListTile(
            title: const Text('Open in-app'),
            subtitle: const Text('Open websites inside the app'),
            value: _openInApp,
            onChanged: (value) {
              setState(() {
                _openInApp = value;
              });
            },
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
            title: const Text('Campus map'),
            subtitle: const Text('IIUM Gombak on Google Maps'),
            onTap: () => _openMap(context),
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
