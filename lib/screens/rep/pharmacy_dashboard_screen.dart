import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/language_service.dart';
import '../../models/user_model.dart';
import '../../models/pharmacy_model.dart';
import '../../models/listing_model.dart';
import '../../models/reservation_model.dart';
import '../../widgets/notifications_sheet.dart';
import 'manage_listings_screen.dart';

class PharmacyDashboardScreen extends StatelessWidget {
  final AuthService authService;
  final DatabaseService dbService;

  const PharmacyDashboardScreen({
    super.key,
    required this.authService,
    required this.dbService,
  });

  @override
  Widget build(BuildContext context) {
    final user = authService.currentUser;
    final pharmacyId = user.linkedPharmacyId;
    final pharmacy = pharmacyId != null ? dbService.getPharmacy(pharmacyId) : null;
    final lang = LanguageService();

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.t('rep_dashboard_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          Builder(
            builder: (context) {
              final unread = dbService.getUnreadNotificationCount(user);
              return IconButton(
                tooltip: lang.isAmharic ? 'ማሳወቂያዎች' : 'Notifications',
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(Icons.notifications_outlined),
                ),
                onPressed: () => NotificationsSheet.show(
                  context,
                  user: user,
                  dbService: dbService,
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User status card
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 24,
                      backgroundColor: Color(0xFF0F766E),
                      child: Icon(Icons.person, color: Colors.white),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text(user.email, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFCCFBF1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              user.role.displayName,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0F766E)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Linked Pharmacy Card
            if (pharmacy != null) ...[
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: pharmacy.status == PharmacyStatus.approved
                        ? const Color(0xFF0F766E).withOpacity(0.4)
                        : Colors.orange.shade300,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Linked Pharmacy', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: pharmacy.status == PharmacyStatus.approved
                                  ? const Color(0xFFDCFCE7)
                                  : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              pharmacy.status.displayName,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: pharmacy.status == PharmacyStatus.approved
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(pharmacy.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text('${pharmacy.address} • License: ${pharmacy.licenseNumber}',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0F766E),
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.inventory, size: 18),
                              label: const Text('Manage Stock Listings'),
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ManageListingsScreen(
                                      pharmacy: pharmacy,
                                      authService: authService,
                                      dbService: dbService,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Inventory Alerts & Reservation Summary
              Builder(
                builder: (context) {
                  final lowStock = dbService.getLowStockListings(pharmacy.id);
                  final expiring = dbService.getExpiringListings(pharmacy.id);
                  final pharmReservations = dbService.getReservationsForPharmacy(pharmacy.id);
                  final pendingRes = pharmReservations
                      .where((r) => r.status == ReservationStatus.pending)
                      .length;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildAlertTile(
                              'Low Stock',
                              '${lowStock.length}',
                              Colors.orange.shade700,
                              Icons.warning_amber_rounded,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildAlertTile(
                              'Expiring <=30d',
                              '${expiring.length}',
                              Colors.red.shade700,
                              Icons.event_busy_outlined,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildAlertTile(
                              'Pending Res.',
                              '$pendingRes',
                              const Color(0xFF0F766E),
                              Icons.receipt_long_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Customer Reservation Requests',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      if (pharmReservations.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Text(
                              'No reservation requests for ${pharmacy.name} yet.',
                              style: const TextStyle(color: Colors.grey, fontSize: 12.5),
                            ),
                          ),
                        )
                      else
                        ...pharmReservations.map((res) {
                          final med = dbService.getMedicine(res.medicineId);
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${med?.genericName ?? "Medicine"} (${res.quantity}x)',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      Chip(
                                        label: Text(
                                          res.status.displayName(),
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'Customer: ${res.customerName}',
                                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                                  ),
                                  if (res.notes != null && res.notes!.isNotEmpty)
                                    Text(
                                      'Note: ${res.notes!}',
                                      style: const TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic),
                                    ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      if (res.status == ReservationStatus.pending) ...[
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF0F766E),
                                            foregroundColor: Colors.white,
                                            visualDensity: VisualDensity.compact,
                                          ),
                                          onPressed: () => dbService.updateReservationStatus(
                                            reservationId: res.id,
                                            newStatus: ReservationStatus.accepted,
                                            actingUser: user,
                                          ),
                                          child: const Text('Accept'),
                                        ),
                                        OutlinedButton(
                                          onPressed: () => dbService.updateReservationStatus(
                                            reservationId: res.id,
                                            newStatus: ReservationStatus.rejected,
                                            actingUser: user,
                                          ),
                                          child: const Text('Reject'),
                                        ),
                                      ] else if (res.status == ReservationStatus.accepted) ...[
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF0F766E),
                                            foregroundColor: Colors.white,
                                            visualDensity: VisualDensity.compact,
                                          ),
                                          onPressed: () => dbService.updateReservationStatus(
                                            reservationId: res.id,
                                            newStatus: ReservationStatus.readyForPickup,
                                            actingUser: user,
                                          ),
                                          child: const Text('Ready for Pickup'),
                                        ),
                                      ] else if (res.status == ReservationStatus.readyForPickup) ...[
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF15803D),
                                            foregroundColor: Colors.white,
                                            visualDensity: VisualDensity.compact,
                                          ),
                                          onPressed: () => dbService.updateReservationStatus(
                                            reservationId: res.id,
                                            newStatus: ReservationStatus.collected,
                                            actingUser: user,
                                          ),
                                          child: const Text('Mark Collected'),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                    ],
                  );
                },
              ),
            ] else ...[
              // No linked pharmacy yet
              Card(
                color: const Color(0xFFFFFBEB),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFFDE68A)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'No Pharmacy Linked to This Account',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF92400E)),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Submit a registration for your pharmacy to have it verified by the platform administrator.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF78350F)),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD97706),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.add_business),
                        label: const Text('Submit Pharmacy Registration'),
                        onPressed: () {
                          // Navigate to registration
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 16),

            // Quick Stats
            if (pharmacy != null) ...[
              const Text('Stock Reporting Overview', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _buildStatsGrid(pharmacy),
            ],

            const SizedBox(height: 16),

            // Responsibilities & Guidelines (Section 1.5)
            Card(
              elevation: 0,
              color: Colors.grey.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Representative Guidelines', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    SizedBox(height: 6),
                    Text(
                      '• Reconfirm stock availability regularly. Outdated listings (>48h) will display warnings to customers.\n'
                      '• Ensure reported prices and pack specifications are accurate.\n'
                      '• Keep pharmacy operating hours and contact numbers updated to avoid customer travel friction.',
                      style: TextStyle(fontSize: 12, height: 1.4, color: Colors.black87),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsGrid(Pharmacy pharmacy) {
    final listings = dbService.getListingsForPharmacy(pharmacy.id);
    final inStock = listings.where((l) => l.status == AvailabilityStatus.available).length;
    final lowStock = listings.where((l) => l.status == AvailabilityStatus.limited).length;
    final outOfStock = listings.where((l) => l.status == AvailabilityStatus.unavailable).length;

    return Row(
      children: [
        _buildStatCard('Total Listed', '${listings.length}', Colors.blueGrey),
        const SizedBox(width: 8),
        _buildStatCard('In Stock', '$inStock', const Color(0xFF0F766E)),
        const SizedBox(width: 8),
        _buildStatCard('Low Stock', '$lowStock', const Color(0xFFD97706)),
        const SizedBox(width: 8),
        _buildStatCard('Out of Stock', '$outOfStock', const Color(0xFFB91C1C)),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 2),
            Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertTile(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: const TextStyle(fontSize: 10.5, color: Colors.black87), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
