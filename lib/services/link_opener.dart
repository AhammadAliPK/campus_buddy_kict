import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

class LinkOpener {
  /// Tries to open [uriString]; returns false (and shows nothing) if it can't.
  static Future<bool> open(String uriString, {bool inApp = false}) async {
    try {
      final uri = Uri.parse(uriString);
      return await launchUrl(
        uri,
        mode: inApp
            ? LaunchMode.inAppBrowserView
            : LaunchMode.externalApplication,
      );
    } catch (e) {
      debugPrint('LinkOpener: could not launch $uriString — $e');
      return false;
    }
  }
}