import 'package:flutter/material.dart';
import '../../models/pharmacy_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/location_service.dart';
import '../../widgets/availability_badge.dart';
import '../../widgets/freshness_indicator.dart';
import '../customer/report_inaccurate_screen.dart';

class PharmacyDetailScreen extends StatefulWidget {
  final Pharmacy pharmacy;
  final AuthService authService;
  final DatabaseService dbService;
  final LocationService locationService;

  const PharmacyDetailScreen({
    super.key,
    required this.pharmacy,
    required this.authService,
    required this.dbService,
    required this.locationService,
  });

  @override
  State<PharmacyDetailScreen> createState() => _PharmacyDetailScreenState();
}

class _PharmacyDetailScreenState extends State<PharmacyDetailScreen> {
  String _inventorySearch = '';

  void _toggleBookmark() {
    if (!widget.authService.canBookmarkOrReport) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to save pharmacies to your list.')),
      );
      return;
    }

    final isSaved = widget.dbService.toggleBookmark(
      widget.authService.currentUser.id,
      widget.pharmacy.id,
      'pharmacy',
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isSaved ? 'Pharmacy added to saved list!' : 'Pharmacy removed from saved list.'),
        duration: const Duration(seconds: 1),
      ),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pharm = widget.pharmacy;
    final listings = widget.dbService.getListingsForPharmacy(pharm.id);
    final distance = widget.locationService.formatDistance(pharm.latitude, pharm.longitude);
    final isSaved = widget.dbService.isBookmarked(widget.authService.currentUser.id, pharm.id);

    final filteredListings = listings.where((listing) {
      if (_inventorySearch.isEmpty) return true;
      final med = widget.dbService.getMedicine(listing.medicineId);
      if (med == null) return false;
      final q = _inventorySearch.toLowerCase();
      return med.genericName.toLowerCase().contains(q) ||
          med.brandName.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(pharm.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_border,
                color: isSaved ? const Color(0xFF0F766E) : null),
            tooltip: 'Save Pharmacy',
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
                    preselectedPharmacyId: pharm.id,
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
            // Pharmacy Header Card
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFCCFBF1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.verified, size: 14, color: Color(0xFF0F766E)),
                            SizedBox(width: 4),
                            Text(
                              'Verified Participating Pharmacy',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F766E),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text('License: ${pharm.licenseNumber}',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(pharm.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 16, color: Color(0xFF0F766E)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text('${pharm.address} (${pharm.area}) • $distance',
                            style: const TextStyle(fontSize: 13, color: Colors.black87)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(pharm.openingHours, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Call & Directions Action Buttons (FR-15)
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F766E),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          icon: const Icon(Icons.phone, size: 18),
                          label: const Text('Call Pharmacy'),
                          onPressed: () => _showCallDialog(context, pharm),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          icon: const Icon(Icons.directions, size: 18),
                          label: const Text('Get Directions'),
                          onPressed: () => _showDirectionsDialog(context, pharm, distance),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Services Section
            if (pharm.services.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Services & Amenities',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: pharm.services.map((s) {
                        return Chip(
                          backgroundColor: Colors.grey.shade100,
                          label: Text(s, style: const TextStyle(fontSize: 12)),
                          padding: EdgeInsets.zero,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 8),

            // Listed Medicines Section
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Reported Medicine Inventory',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Text('${listings.length} items',
                          style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Filter inventory in this pharmacy...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (val) {
                      setState(() {
                        _inventorySearch = val;
                      });
                    },
                  ),
                ],
              ),
            ),

            // Inventory List
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: filteredListings.length,
              itemBuilder: (context, index) {
                final listing = filteredListings[index];
                final med = widget.dbService.getMedicine(listing.medicineId);
                if (med == null) return const SizedBox.shrink();

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  elevation: 0.5,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    med.genericName,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  Text(
                                    '${med.brandName} (${med.strength})',
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF0F766E)),
                                  ),
                                  Text('${med.dosageForm} • ${med.manufacturer}',
                                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                                ],
                              ),
                            ),
                            AvailabilityBadge(status: listing.status, compact: true),
                          ],
                        ),
                        const SizedBox(height: 6),
                        FreshnessIndicator(lastUpdated: listing.lastUpdated, showFullWarning: false),
                        if (listing.notes != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            listing.notes!,
                            style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.grey.shade700),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),

            // Customer Reviews & Ratings Section
            Builder(
              builder: (context) {
                final reviews = widget.dbService.getReviewsForPharmacy(widget.pharmacy.id);
                final avgRating = widget.dbService.getAverageRatingForPharmacy(widget.pharmacy.id);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                              const SizedBox(width: 4),
                              Text(
                                reviews.isEmpty
                                    ? 'Customer Reviews'
                                    : '${avgRating.toStringAsFixed(1)} (${reviews.length} ${reviews.length == 1 ? "review" : "reviews"})',
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          TextButton.icon(
                            onPressed: () => _showReviewDialog(context, widget.pharmacy),
                            icon: const Icon(Icons.rate_review_outlined, size: 16),
                            label: const Text('Write Review'),
                          ),
                        ],
                      ),
                      if (reviews.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: Text(
                            'No reviews yet. Be the first to rate this pharmacy.',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        )
                      else
                        ...reviews.take(5).map(
                          (rev) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            elevation: 0,
                            color: Colors.grey.shade50,
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        rev.userName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      Row(
                                        children: List.generate(
                                          5,
                                          (i) => Icon(
                                            i < rev.rating
                                                ? Icons.star_rounded
                                                : Icons.star_border_rounded,
                                            size: 14,
                                            color: Colors.amber,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (rev.comment.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      rev.comment,
                                      style: const TextStyle(fontSize: 12, color: Colors.black87),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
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

  void _showCallDialog(BuildContext context, Pharmacy pharmacy) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Contact Pharmacy'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Call ${pharmacy.name} to confirm listed products before visiting:'),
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
                  Text(pharmacy.phone, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F766E), foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Simulating telephone call to ${pharmacy.phone}')),
              );
            },
            child: const Text('Call Now'),
          ),
        ],
      ),
    );
  }

  void _showDirectionsDialog(BuildContext context, Pharmacy pharmacy, String distance) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.navigation, color: Color(0xFF0F766E)),
            SizedBox(width: 8),
            Text('Turn-by-Turn Directions'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Destination: ${pharmacy.name}'),
            Text('Estimated Distance: $distance', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F766E))),
            const SizedBox(height: 12),
            const Text('Route Guidance:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 6),
            _buildRouteStep('1', 'Head towards main boulevard (${widget.locationService.currentSelectedArea})'),
            _buildRouteStep('2', 'Continue for approx. 1.2 km towards ${pharmacy.address}'),
            _buildRouteStep('3', 'Arrive at ${pharmacy.name} on the right side'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _buildRouteStep(String num, String step) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 10,
            backgroundColor: const Color(0xFF0F766E),
            child: Text(num, style: const TextStyle(color: Colors.white, fontSize: 10)),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(step, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }

  void _showReviewDialog(BuildContext context, Pharmacy pharmacy) {
    if (!widget.authService.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to submit a pharmacy review.')),
      );
      return;
    }

    int selectedRating = 5;
    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Review ${pharmacy.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return IconButton(
                    icon: Icon(
                      star <= selectedRating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: Colors.amber,
                      size: 30,
                    ),
                    onPressed: () => setDialogState(() => selectedRating = star),
                  );
                }),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: commentController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Your experience (optional)',
                  border: OutlineInputBorder(),
                ),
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
                widget.dbService.submitPharmacyReview(
                  pharmacyId: pharmacy.id,
                  user: widget.authService.currentUser,
                  rating: selectedRating,
                  comment: commentController.text,
                );
                Navigator.pop(ctx);
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Thank you for your review!'),
                    backgroundColor: Color(0xFF0F766E),
                  ),
                );
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }
}
