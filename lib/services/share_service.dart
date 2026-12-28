import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

/// One place for the app's share text, used by Home and the links page.
class ShareService {
  const ShareService._();

  static const String appShareText =
      'Campus Buddy KICT — built in CSCI 4311 at IIUM.';

  static Future<void> shareApp(BuildContext context) async {
    // iPads need an anchor rectangle for the share popover. On phones this
    // is ignored, but passing it keeps the same code working everywhere.
    final box = context.findRenderObject() as RenderBox?;

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: appShareText,
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (e) {
      debugPrint('ShareService: could not share — $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the share sheet on this device'),
          ),
        );
      }
    }
  }
}
