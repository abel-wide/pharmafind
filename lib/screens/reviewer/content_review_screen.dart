import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/language_service.dart';
import '../../models/medicine_model.dart';

class ContentReviewScreen extends StatefulWidget {
  final AuthService authService;
  final DatabaseService dbService;

  const ContentReviewScreen({
    super.key,
    required this.authService,
    required this.dbService,
  });

  @override
  State<ContentReviewScreen> createState() => _ContentReviewScreenState();
}

class _ContentReviewScreenState extends State<ContentReviewScreen> {
  void _reviewMedicine(MedicineProduct med, ReviewStatus status) {
    final success = widget.dbService.reviewEducationalContent(
      medicineId: med.id,
      status: status,
      reviewerUser: widget.authService.currentUser,
    );

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Educational content marked as: ${status.displayName}'),
          backgroundColor: status == ReviewStatus.approved ? const Color(0xFF0F766E) : Colors.red,
        ),
      );
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final medicines = widget.dbService.medicines;
    final lang = LanguageService();

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.t('content_review_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mandate banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF5FF),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE9D5FF)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.verified_user_outlined, color: Color(0xFF7E22CE)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'FR-20 Mandate: Educational descriptions must be reviewed and approved by authorized personnel prior to public display.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF6B21A8), fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            const Text('Medicine Product Catalogue Verification', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),

            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: medicines.length,
              itemBuilder: (context, index) {
                final med = medicines[index];
                final isPending = med.educationalReviewStatus == ReviewStatus.pending;
                final isApproved = med.educationalReviewStatus == ReviewStatus.approved;

                Color badgeColor = isApproved
                    ? const Color(0xFF15803D)
                    : (isPending ? const Color(0xFFB45309) : const Color(0xFFB91C1C));

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: isPending ? Colors.amber.shade300 : Colors.grey.shade200),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${med.genericName} (${med.brandName})',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: badgeColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                med.educationalReviewStatus.displayName,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: badgeColor),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('${med.strength} • ${med.dosageForm} • ${med.manufacturer}',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Educational Text for Review:',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
                              const SizedBox(height: 2),
                              Text(
                                med.educationalDescription ?? 'No educational description submitted.',
                                style: const TextStyle(fontSize: 12, height: 1.35),
                              ),
                              if (med.educationalSource != null) ...[
                                const SizedBox(height: 4),
                                Text('Clinical Source: ${med.educationalSource}',
                                    style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.grey.shade800)),
                              ],
                            ],
                          ),
                        ),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (!isApproved)
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F766E),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                ),
                                icon: const Icon(Icons.check, size: 14),
                                label: const Text('Approve for Publication', style: TextStyle(fontSize: 12)),
                                onPressed: () => _reviewMedicine(med, ReviewStatus.approved),
                              ),
                            if (isApproved)
                              OutlinedButton.icon(
                                icon: const Icon(Icons.undo, size: 14),
                                label: const Text('Re-evaluate / Revoke', style: TextStyle(fontSize: 12)),
                                onPressed: () => _reviewMedicine(med, ReviewStatus.pending),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
