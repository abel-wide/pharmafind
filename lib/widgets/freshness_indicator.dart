import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/language_service.dart';

class FreshnessIndicator extends StatelessWidget {
  final DateTime lastUpdated;
  final bool showFullWarning;

  const FreshnessIndicator({
    super.key,
    required this.lastUpdated,
    this.showFullWarning = true,
  });

  String _formatRelativeTime(DateTime dateTime, bool isAmharic) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 60) {
      return isAmharic ? 'ከ${diff.inMinutes} ደቂቃ በፊት' : '${diff.inMinutes} min ago';
    } else if (diff.inHours < 24) {
      return isAmharic ? 'ከ${diff.inHours} ሰዓት በፊት' : '${diff.inHours} hr ago';
    } else if (diff.inDays == 1) {
      return isAmharic ? 'ትናንት' : 'Yesterday';
    } else if (diff.inDays < 7) {
      return isAmharic ? 'ከ${diff.inDays} ቀናት በፊት' : '${diff.inDays} days ago';
    } else {
      return DateFormat('MMM dd, yyyy').format(dateTime);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService();
    final isAmharic = lang.isAmharic;
    final diff = DateTime.now().difference(lastUpdated);
    final isOutdated = diff.inHours >= 48;

    if (!isOutdated) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.access_time, size: 14, color: Colors.grey.shade600),
          const SizedBox(width: 4),
          Text(
            '${lang.t('updated_prefix')} ${_formatRelativeTime(lastUpdated, isAmharic)}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
        ],
      );
    }

    if (!showFullWarning) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFFF59E0B)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber_rounded, size: 12, color: Color(0xFFB45309)),
            const SizedBox(width: 4),
            Text(
              isAmharic
                  ? 'ሪፖርት የተደረገው ${_formatRelativeTime(lastUpdated, true)}'
                  : 'Reported ${_formatRelativeTime(lastUpdated, false)}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFFB45309),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Color(0xFFD97706),
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAmharic
                      ? 'የመረጃ ትኩስነት ማስጠንቀቂያ፦ ${_formatRelativeTime(lastUpdated, true)}'
                      : 'Freshness Warning: Reported ${_formatRelativeTime(lastUpdated, false)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isAmharic
                      ? 'ክምችቱ ለመጨረሻ ጊዜ የተረጋገጠው በ ${DateFormat('MMM d, yyyy h:mm a').format(lastUpdated)} ነው። ከመጓዝዎ በፊት በስልክ ደውለው ያረጋግጡ።'
                      : 'Availability was last confirmed on ${DateFormat('EEE, MMM d, yyyy h:mm a').format(lastUpdated)}. Stock may have changed. Always call the pharmacy before travelling.',
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.3,
                    color: Color(0xFF78350F),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
