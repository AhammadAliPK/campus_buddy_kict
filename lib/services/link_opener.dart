import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

class LinkOpener {
  static Future<bool> open(String uriString, {bool inApp = false}) async {
    final uri = Uri.parse(uriString);
    try {
      final mode = inApp
          ? LaunchMode.inAppBrowserView
          : LaunchMode.externalApplication;

      return await launchUrl(uri, mode: mode);
    } catch (e) {
      debugPrint('LinkOpener: could not launch $uriString -> $e');
      return false;
    }
  }
}