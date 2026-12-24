import 'package:flutter/material.dart';
import '../models/listing_model.dart';

class AvailabilityBadge extends StatelessWidget {
  final AvailabilityStatus status;
  final bool compact;

  const AvailabilityBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    Color primaryColor;
    Color backgroundColor;
    IconData icon;
    String statusText = status.displayName;
    String accessibilityTag = status.accessibilitySymbol;

    switch (status) {
      case AvailabilityStatus.available:
        primaryColor = const Color(0xFF0F766E); // Deep Teal
        backgroundColor = const Color(0xFFCCFBF1); // Light Mint
        icon = Icons.check_circle_outline;
        break;
      case AvailabilityStatus.limited:
        primaryColor = const Color(0xFFB45309); // Warm Amber
        backgroundColor = const Color(0xFFFEF3C7); // Light Amber
        icon = Icons.report_problem_outlined;
        break;
      case AvailabilityStatus.unavailable:
        primaryColor = const Color(0xFFB91C1C); // Crimson Red
        backgroundColor = const Color(0xFFFEE2E2); // Light Red
        icon = Icons.cancel_outlined;
        break;
      case AvailabilityStatus.notRecentlyConfirmed:
        primaryColor = const Color(0xFF475569); // Slate Grey
        backgroundColor = const Color(0xFFF1F5F9); // Light Slate
        icon = Icons.help_outline;
        break;
    }

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: primaryColor.withOpacity(0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: primaryColor),
            const SizedBox(width: 4),
            Text(
              statusText,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: primaryColor,
              ),
            ),
          ],
        ),
      );
    }

    return Semantics(
      label: 'Availability status: $statusText, $accessibilityTag',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: primaryColor.withOpacity(0.5), width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: primaryColor),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
                Text(
                  accessibilityTag,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: primaryColor.withOpacity(0.85),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
