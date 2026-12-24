import 'package:flutter/material.dart';
import '../services/language_service.dart';

class MedicalDisclaimerBanner extends StatelessWidget {
  final bool compact;

  const MedicalDisclaimerBanner({
    super.key,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService();

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          border: Border.all(color: const Color(0xFFBBF7D0)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            const Icon(Icons.health_and_safety_outlined, size: 16, color: Color(0xFF15803D)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                lang.t('notice_compact'),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF166534),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: Color(0xFF1D4ED8),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lang.t('notice_title'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E40AF),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  lang.t('notice_body'),
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    color: Colors.blue.shade900.withValues(alpha: 0.85),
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

class EmptySearchDisclaimer extends StatelessWidget {
  final String query;

  const EmptySearchDisclaimer({super.key, required this.query});

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService();

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 48,
            color: Color(0xFF64748B),
          ),
          const SizedBox(height: 12),
          Text(
            lang.isAmharic
                ? 'ለ"$query" ተዛማጅ ዝርዝር አልተገኘም'
                : 'No Listings Found for "$query"',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            lang.isAmharic
                ? 'ጠቃሚ ማሳሰቢያ፦ ውጤት አለመገኘቱ በዚህ መተግበሪያ ላይ አለመመዝገቡን ብቻ እንጂ መድኃኒቱ በአካባቢዎ ሌሎች ፋርማሲዎች ውስጥ አለመኖሩን አያረጋግጥም።'
                : 'Important: A missing search result only means no matching listing was found on this platform. It does not prove that the medicine is unavailable in your area or at other non-participating pharmacies.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.refresh, size: 16),
            label: Text(
              lang.isAmharic
                  ? 'ማጣሪያውን አጽዳና በዋና ስም ፈልግ'
                  : 'Clear Filters & Try Generic Name',
            ),
          ),
        ],
      ),
    );
  }
}
