import 'package:flutter/material.dart';
import '../../models/medicine_model.dart';
import '../../models/pharmacy_model.dart';
import '../../models/listing_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/location_service.dart';
import '../../widgets/availability_badge.dart';
import '../../widgets/freshness_indicator.dart';
import '../../widgets/disclaimer_banner.dart';
import '../pharmacy/pharmacy_detail_screen.dart';
import '../customer/report_inaccurate_screen.dart';

class MedicineDetailScreen extends StatefulWidget {
  final MedicineProduct medicine;
  final AuthService authService;
  final DatabaseService dbService;
  final LocationService locationService;

  const MedicineDetailScreen({
    super.key,
    required this.medicine,
    required this.authService,
    required this.dbService,
    required this.locationService,
  });

  @override
  State<MedicineDetailScreen> createState() => _MedicineDetailScreenState();
}

class _MedicineDetailScreenState extends State<MedicineDetailScreen> {
  String _sortBy = 'nearest'; // 'nearest', 'lowest_price', 'in_stock'

  void _toggleBookmark() {
    if (!widget.authService.canBookmarkOrReport) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in or switch to Registered Customer to save items.'),
        ),
      );
      return;
    }

    final isSaved = widget.dbService.toggleBookmark(
      widget.authService.currentUser.id,
      widget.medicine.id,
      'medicine',
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isSaved ? 'Medicine saved to your list!' : 'Medicine removed from saved list.'),
        duration: const Duration(seconds: 1),
      ),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final med = widget.medicine;
    final isSaved = widget.dbService.isBookmarked(
      widget.authService.currentUser.id,
      med.id,
    );
    final rawListings = widget.dbService.getActiveListingsForMedicine(
      med.id,
      areaFilter: widget.locationService.currentSelectedArea,
    );
    final listingsData = List<Map<String, dynamic>>.from(rawListings);
    if (_sortBy == 'lowest_price') {
      listingsData.sort((a, b) {
        final pa = (a['listing'] as PharmacyListing).price ?? double.infinity;
        final pb = (b['listing'] as PharmacyListing).price ?? double.infinity;
        return pa.compareTo(pb);
      });
    } else if (_sortBy == 'in_stock') {
      listingsData.sort((a, b) {
        final sa = (a['listing'] as PharmacyListing).status.index;
        final sb = (b['listing'] as PharmacyListing).status.index;
        return sa.compareTo(sb);
      });
    } else {
      listingsData.sort((a, b) {
        final pa = a['pharmacy'] as Pharmacy;
        final pb = b['pharmacy'] as Pharmacy;
        final da = widget.locationService.calculateDistance(pa.latitude, pa.longitude);
        final db = widget.locationService.calculateDistance(pb.latitude, pb.longitude);
        return da.compareTo(db);
      });
    }

    double? bestPrice;
    for (final item in listingsData) {
      final l = item['listing'] as PharmacyListing;
      if (l.price != null && l.status != AvailabilityStatus.unavailable) {
        if (bestPrice == null || l.price! < bestPrice) {
          bestPrice = l.price;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(med.genericName, style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(
              isSaved ? Icons.bookmark : Icons.bookmark_border,
              color: isSaved ? const Color(0xFF0F766E) : null,
            ),
            tooltip: 'Save item',
            onPressed: _toggleBookmark,
          ),
          IconButton(
            icon: const Icon(Icons.flag_outlined),
            tooltip: 'Report Inaccurate Information',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ReportInaccurateScreen(
                    authService: widget.authService,
                    dbService: widget.dbService,
                    preselectedMedicineId: med.id,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Medicine Header Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFCCFBF1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          med.category ?? 'Essential Medicine',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: med.isCountryConfirmed
                              ? const Color(0xFFEFF6FF)
                              : const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: med.isCountryConfirmed
                                ? const Color(0xFF93C5FD)
                                : const Color(0xFFFDE68A),
                          ),
                        ),
                        child: Text(
                          'Origin: ${med.countryDisplay}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: med.isCountryConfirmed
                                ? const Color(0xFF1D4ED8)
                                : const Color(0xFFB45309),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    med.genericName,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Brand Name: ${med.brandName}',
                    style: const TextStyle(fontSize: 16, color: Color(0xFF0F766E), fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  // Specifications Grid
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildSpecItem('Strength', med.strength, Icons.straighten),
                        _buildSpecItem('Dosage Form', med.dosageForm, Icons.medication_liquid),
                        _buildSpecItem('Manufacturer', med.manufacturer, Icons.factory),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Educational Description Section (FR-20)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Card(
                elevation: 0,
                color: const Color(0xFFF0FDF4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFBBF7D0)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.school_outlined, size: 18, color: Color(0xFF15803D)),
                          const SizedBox(width: 8),
                          const Text(
                            'Educational Information (Non-Prescriptive)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF166534),
                            ),
                          ),
                          const Spacer(),
                          if (med.hasApprovedEducationalInfo)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'Reviewed',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF15803D),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (med.hasApprovedEducationalInfo) ...[
                        Text(
                          med.educationalDescription!,
                          style: const TextStyle(fontSize: 12.5, height: 1.4, color: Color(0xFF14532D)),
                        ),
                        if (med.educationalSource != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Source: ${med.educationalSource}',
                            style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.green.shade900),
                          ),
                        ],
                      ] else ...[
                        const Text(
                          'Educational information for this formulation is currently awaiting clinical content review.',
                          style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Medical Disclaimer
            const MedicalDisclaimerBanner(compact: true),

            const SizedBox(height: 12),

            // Participating Pharmacies & Price Comparison Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Participating Pharmacies & Price Comparison',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Text(
                    '${listingsData.length} ${listingsData.length == 1 ? "pharmacy" : "pharmacies"}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),

            if (listingsData.isNotEmpty) ...[
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Nearest', style: TextStyle(fontSize: 12)),
                      selected: _sortBy == 'nearest',
                      selectedColor: const Color(0xFFCCFBF1),
                      onSelected: (_) => setState(() => _sortBy = 'nearest'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Lowest Price', style: TextStyle(fontSize: 12)),
                      selected: _sortBy == 'lowest_price',
                      selectedColor: const Color(0xFFCCFBF1),
                      onSelected: (_) => setState(() => _sortBy = 'lowest_price'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('In Stock First', style: TextStyle(fontSize: 12)),
                      selected: _sortBy == 'in_stock',
                      selectedColor: const Color(0xFFCCFBF1),
                      onSelected: (_) => setState(() => _sortBy = 'in_stock'),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 8),

            if (listingsData.isEmpty)
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(Icons.store_mall_directory_outlined, size: 40, color: Colors.grey),
                      const SizedBox(height: 8),
                      Text(
                        'No participating pharmacies have listed ${med.genericName} in ${widget.locationService.currentSelectedArea}.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Note: This does not guarantee the medicine is unavailable in non-participating stores.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: listingsData.length,
                itemBuilder: (context, index) {
                  final data = listingsData[index];
                  final PharmacyListing listing = data['listing'];
                  final Pharmacy pharmacy = data['pharmacy'];
                  final distance = widget.locationService.formatDistance(
                    pharmacy.latitude,
                    pharmacy.longitude,
                  );

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 1,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pharmacy.name,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${pharmacy.area} • $distance',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                    Text(
                                      pharmacy.openingHours,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              AvailabilityBadge(status: listing.status),
                            ],
                          ),

                          // Freshness indicator or warning (FR-14 & Section 3.8.1)
                          FreshnessIndicator(lastUpdated: listing.lastUpdated),

                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              if (bestPrice != null &&
                                  listing.price != null &&
                                  listing.price == bestPrice &&
                                  listing.status != AvailabilityStatus.unavailable)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDCFCE7),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    '★ Best Price',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF166534),
                                    ),
                                  ),
                                ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Qty: ${listing.quantity}${listing.batchNumber != null ? " • Batch ${listing.batchNumber}" : ""}',
                                  style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                                ),
                              ),
                            ],
                          ),

                          if (listing.notes != null && listing.notes!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Note: ${listing.notes!}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.grey.shade800,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],

                          const Divider(height: 20),

                          // Action Buttons: Contact Pharmacy (FR-15), Reserve & Directions
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              if (listing.price != null)
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Estimated Price',
                                      style: TextStyle(fontSize: 10, color: Colors.grey),
                                    ),
                                    Text(
                                      'ETB ${listing.price!.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0F766E),
                                      ),
                                    ),
                                  ],
                                ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  OutlinedButton.icon(
                                    icon: const Icon(Icons.phone, size: 14),
                                    label: const Text('Call', style: TextStyle(fontSize: 12)),
                                    onPressed: () {
                                      _showCallDialog(context, pharmacy);
                                    },
                                  ),
                                  const SizedBox(width: 6),
                                  if (listing.status != AvailabilityStatus.unavailable &&
                                      listing.quantity > 0) ...[
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(0xFF0F766E),
                                        side: const BorderSide(color: Color(0xFF0F766E)),
                                      ),
                                      icon: const Icon(Icons.bookmark_add_outlined, size: 14),
                                      label: const Text('Reserve', style: TextStyle(fontSize: 12)),
                                      onPressed: () => _showReserveDialog(
                                        context,
                                        med,
                                        pharmacy,
                                        listing,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF0F766E),
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(Icons.directions, size: 14),
                                    label: const Text('Directions', style: TextStyle(fontSize: 12)),
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => PharmacyDetailScreen(
                                            pharmacy: pharmacy,
                                            authService: widget.authService,
                                            dbService: widget.dbService,
                                            locationService: widget.locationService,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 16, color: const Color(0xFF0F766E)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        const SizedBox(height: 2),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  void _showCallDialog(BuildContext context, Pharmacy pharmacy) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.phone, color: Color(0xFF0F766E)),
            SizedBox(width: 8),
            Text('Confirm Before Travelling'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Contact ${pharmacy.name} directly to confirm stock:'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.phone_in_talk, color: Color(0xFF0F766E)),
                  const SizedBox(width: 12),
                  Text(
                    pharmacy.phone,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Operating Hours: ',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            Text(pharmacy.openingHours, style: const TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.call, size: 16),
            label: const Text('Simulate Call'),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Simulating call to ${pharmacy.name} at ${pharmacy.phone}...'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showReserveDialog(
    BuildContext context,
    MedicineProduct med,
    Pharmacy pharmacy,
    PharmacyListing listing,
  ) {
    if (!widget.authService.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to submit a medicine reservation.'),
        ),
      );
      return;
    }

    int qty = 1;
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Reserve Medicine'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${med.genericName} (${med.strength})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                pharmacy.name,
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Quantity (Max ${listing.quantity}):'),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: qty > 1
                            ? () => setDialogState(() => qty--)
                            : null,
                      ),
                      Text(
                        '$qty',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: qty < listing.quantity
                            ? () => setDialogState(() => qty++)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
              TextField(
                controller: notesController,
                decoration: const InputDecoration(
                  labelText: 'Pickup note (optional)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Note: A reservation is not a medical prescription or authorization to dispense prescription-only medicines.',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final res = widget.dbService.submitReservation(
                  listingId: listing.id,
                  quantity: qty,
                  customer: widget.authService.currentUser,
                  notes: notesController.text.trim().isEmpty
                      ? null
                      : notesController.text.trim(),
                );
                Navigator.pop(ctx);
                if (res != null) {
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Reservation submitted for $qty x ${med.genericName} at ${pharmacy.name}.',
                      ),
                      backgroundColor: const Color(0xFF0F766E),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Insufficient stock for this reservation.'),
                      backgroundColor: Colors.red.shade700,
                    ),
                  );
                }
              },
              child: const Text('Confirm Reservation'),
            ),
          ],
        ),
      ),
    );
  }
}
