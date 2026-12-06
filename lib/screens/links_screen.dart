import 'dart:io';

import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/services/link_opener.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

// Model for each campus link
class LinkItem {
  final String title, subtitle;
  final IconData icon;
  final String uri;

  const LinkItem(this.title, this.subtitle, this.icon, this.uri);
}

// List of campus websites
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
    Icons.language,
    'https://centre.iium.edu.my/celpad/',
  ),
];

class LinksScreen extends StatefulWidget {
  const LinksScreen({super.key});

  @override
  State<LinksScreen> createState() => _LinksScreenState();
}

class _LinksScreenState extends State<LinksScreen> {
  bool _openInApp = false;

  // Open a URI and show a message if it fails
  Future<void> _open(BuildContext context, String uri) async {
    final ok = await LinkOpener.open(
      uri,
      mode: _openInApp
          ? LaunchMode.inAppBrowserView
          : LaunchMode.externalApplication,
    );

    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot open $uri on this device')),
      );
    }
  }

  // Open phone dialer
  void _callHotline(BuildContext context) {
    _open(context, 'tel:+60361964000');
  }

  // Open email app with personalized subject and body
  // Open email app with prefilled subject and body
  void _emailAdvisor(BuildContext context) {
    LinkOpener.open(
      'mailto:nadhrah@iium.edu.my?subject=Advising%20session'
      '&body=Assalamualaikum%2C%20I%20would%20like%20to%20book%20a%20slot.'
      '%20My%20matric%20number%20is%202315926.',
      mode: LaunchMode.externalApplication,
    );
  }

  // Open campus location
  void _openMap(BuildContext context) {
    _open(
      context,
      Platform.isAndroid
          ? 'geo:3.0717,101.7182?q=IIUM+Gombak+Campus'
          : 'https://maps.apple.com/?q=IIUM+Gombak+Campus'
                '&ll=3.0717,101.7182',
    );
  }

  // Open Kuantan campus location
  void _openKuantanMap(BuildContext context) {
    _open(
      context,
      Platform.isAndroid
          ? 'geo:3.84618,103.30821?q=IIUM+Kuantan+Campus'
          : 'https://maps.apple.com/?q=IIUM+Kuantan+Campus'
                '&ll=3.84618,103.30821',
    );
  }

  // Open device sharing menu
  void _share(BuildContext context) {
    SharePlus.instance.share(
      ShareParams(text: 'Campus Buddy KICT — built in CSCI 4311 at IIUM.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campus links')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // Open website links in-app or externally
          SwitchListTile(
            title: const Text('Open in-app'),
            subtitle: Text(
              _openInApp
                  ? 'Websites open inside Campus Buddy'
                  : 'Websites open in external browser',
            ),
            value: _openInApp,
            onChanged: (value) {
              setState(() {
                _openInApp = value;
              });
            },
          ),
          // Campus websites
          ..._links.map(
            (link) => Card(
              child: ListTile(
                leading: Icon(link.icon),
                title: Text(link.title),
                subtitle: Text(link.subtitle),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => _open(context, link.uri),
              ),
            ),
          ),

          const Divider(),

          // Campus map
          ListTile(
            leading: const Icon(Icons.map),
            title: const Text('Campus map'),
            subtitle: const Text('IIUM Gombak on Google Maps'),
            onTap: () => _openMap(context),
          ),

          // Kuantan campus map
          ListTile(
            leading: const Icon(Icons.location_on),
            title: const Text('Kuantan campus map'),
            subtitle: const Text('IIUM Kuantan on Maps'),
            onTap: () => _openKuantanMap(context),
          ),

          // University hotline
          ListTile(
            leading: const Icon(Icons.phone),
            title: const Text('Call university hotline'),
            subtitle: const Text('+60 3-6196 4000'),
            onTap: () => _callHotline(context),
          ),

          // Email advisor
          ListTile(
            leading: const Icon(Icons.mail),
            title: const Text('Email academic advisor'),
            subtitle: const Text('Prefilled subject & body'),
            onTap: () => _emailAdvisor(context),
          ),

          const Divider(),

          // Share app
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
