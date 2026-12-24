import 'package:flutter/material.dart';
import '../models/listing_model.dart';
import '../services/language_service.dart';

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
    final lang = LanguageService();
    Color primaryColor;
    Color backgroundColor;
    IconData icon;
    String statusText;
    String accessibilityTag;

    switch (status) {
      case AvailabilityStatus.available:
        primaryColor = const Color(0xFF0F766E);
        backgroundColor = const Color(0xFFCCFBF1);
        icon = Icons.check_circle_outline;
        statusText = lang.t('status_available');
        accessibilityTag = lang.t('sym_available');
        break;
      case AvailabilityStatus.limited:
        primaryColor = const Color(0xFFB45309);
        backgroundColor = const Color(0xFFFEF3C7);
        icon = Icons.report_problem_outlined;
        statusText = lang.t('status_limited');
        accessibilityTag = lang.t('sym_limited');
        break;
      case AvailabilityStatus.unavailable:
        primaryColor = const Color(0xFFB91C1C);
        backgroundColor = const Color(0xFFFEE2E2);
        icon = Icons.cancel_outlined;
        statusText = lang.t('status_unavailable');
        accessibilityTag = lang.t('sym_unavailable');
        break;
      case AvailabilityStatus.notRecentlyConfirmed:
        primaryColor = const Color(0xFF475569);
        backgroundColor = const Color(0xFFF1F5F9);
        icon = Icons.help_outline;
        statusText = lang.t('status_unconfirmed');
        accessibilityTag = lang.t('sym_unconfirmed');
        break;
    }

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: primaryColor.withValues(alpha: 0.4)),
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
          border: Border.all(color: primaryColor.withValues(alpha: 0.5), width: 1.2),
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
                    color: primaryColor.withValues(alpha: 0.85),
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
