import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

class LinkOpener {
  /// Tries to open [uriString]; returns false (and shows nothing) if it can't.
  static Future<bool> open(String uriString, {bool inApp = false}) async {
    try {
      final uri = Uri.parse(uriString);
      final useInApp =
          inApp && (uri.scheme == 'http' || uri.scheme == 'https');
      return await launchUrl(
        uri,
        mode: useInApp
            ? LaunchMode.inAppBrowserView
            : LaunchMode.externalApplication,
      );
    } catch (e) {
      // No app registered for the scheme (e.g. geo:/mailto:/tel: on the
      // iOS Simulator), malformed URI, restricted mode.
      debugPrint('LinkOpener: could not launch $uriString: $e');
      return false;
    }
  }
}