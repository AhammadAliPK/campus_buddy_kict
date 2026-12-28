import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// A small service that knows how to open a URI with the right app.
///
/// The URI scheme decides what happens: `https:` opens the browser,
/// `tel:` opens the dialer, `mailto:` opens the mail app, and `geo:` opens
/// a maps app on Android.
class LinkOpener {
  const LinkOpener._();

  /// Tries to open [uriString].
  ///
  /// Returns `false` (instead of throwing) when no app can handle the URI,
  /// so the screen can show a SnackBar and the app keeps running.
  static Future<bool> open(
    String uriString, {
    LaunchMode mode = LaunchMode.externalApplication,
  }) async {
    try {
      final uri = Uri.parse(uriString);
      return await launchUrl(uri, mode: mode);
    } catch (e) {
      // Log the reason: "no app registered for the scheme", a malformed
      // URI, restricted mode, etc. A silent failure would be impossible
      // to debug.
      debugPrint('LinkOpener: could not launch $uriString — $e');
      return false;
    }
  }
}
