import 'package:flutter/material.dart';

/// Custom reusable widget (Core Spec #7) used on List tiles and Detail screen
class StatusBadge extends StatelessWidget {
  final String status;
  final bool large;

  const StatusBadge({
    super.key,
    required this.status,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    final Color textColor;

    switch (status) {
      case 'Open':
        bgColor = const Color(0xFF8A8A8E);
        textColor = Colors.white;
        break;
      case 'In progress':
        bgColor = const Color(0xFFE7B874);
        textColor = const Color(0xFF3E2700);
        break;
      case 'Done':
        bgColor = const Color(0xFF77A876);
        textColor = Colors.white;
        break;
      default:
        bgColor = Colors.grey.shade400;
        textColor = Colors.black87;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 16 : 10,
        vertical: large ? 6 : 4,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: textColor,
          fontSize: large ? 14 : 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}