import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

class LinkOpener {
  static Future<bool> open(String urlString) async {
    final uri= Uri.parse(urlString);
    try{
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('LinkOpener:could not launch$urlString - $e');
      return false;
    }
  }
}