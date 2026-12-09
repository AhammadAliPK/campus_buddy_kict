import 'package:share_plus/share_plus.dart';

/// One place for the share text, used by Home and the links page.
void shareCampusBuddy() => SharePlus.instance.share(
  ShareParams(text: 'Campus Buddy KICT — built in CSCI 4311 at IIUM.'),
);
