import 'package:flutter/material.dart';
import '../../models/reservation_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/language_service.dart';
import '../search/medicine_detail_screen.dart';
import '../pharmacy/pharmacy_detail_screen.dart';
import '../../services/location_service.dart';

class SavedItemsScreen extends StatelessWidget {
  final AuthService authService;
  final DatabaseService dbService;

  const SavedItemsScreen({
    super.key,
    required this.authService,
    required this.dbService,
  });

  Color _statusColor(ReservationStatus status) {
    switch (status) {
      case ReservationStatus.pending:
        return Colors.orange.shade700;
      case ReservationStatus.accepted:
      case ReservationStatus.readyForPickup:
        return const Color(0xFF0F766E);
      case ReservationStatus.collected:
        return const Color(0xFF15803D);
      case ReservationStatus.rejected:
      case ReservationStatus.cancelled:
      case ReservationStatus.expired:
        return Colors.red.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = authService.currentUser;
    final savedItems = dbService.getSavedItemsForUser(user.id);
    final myReservations = dbService.getReservationsForCustomer(user.id);
    final locationService = LocationService();
    final lang = LanguageService();
    final isAm = lang.isAmharic;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(lang.t('saved_items_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
          bottom: TabBar(
            labelColor: const Color(0xFF0F766E),
            indicatorColor: const Color(0xFF0F766E),
            tabs: [
              Tab(
                text: isAm
                    ? 'የተቀመጡ (${savedItems.length})'
                    : 'Saved (${savedItems.length})',
              ),
              Tab(
                text: isAm
                    ? 'ቦታ ማስያዝ (${myReservations.length})'
                    : 'Reservations (${myReservations.length})',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Saved Items
            savedItems.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.bookmark_border_rounded, size: 54, color: Colors.grey),
                          const SizedBox(height: 12),
                          Text(lang.t('no_saved_items'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 6),
                          Text(
                            isAm
                                ? 'አስፈላጊ መድኃኒቶችን እና ፋርማሲዎችን ክምችታቸውን በፍጥነት ለማየት እዚህ ማስቀመጥ ይችላሉ።'
                                : 'You can bookmark essential medicines and frequent pharmacies to check their stock availability quickly.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: savedItems.length,
                    itemBuilder: (context, index) {
                      final item = savedItems[index];

                      if (item.itemType == 'medicine') {
                        final med = dbService.getMedicine(item.itemId);
                        if (med == null) return const SizedBox.shrink();

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFCCFBF1),
                              child: Icon(Icons.medication, color: Color(0xFF0F766E)),
                            ),
                            title: Text('${med.genericName} (${med.brandName})', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('${med.strength} • ${med.dosageForm} • ${med.manufacturer}'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => MedicineDetailScreen(
                                    medicine: med,
                                    authService: authService,
                                    dbService: dbService,
                                    locationService: locationService,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      } else {
                        final pharm = dbService.getPharmacy(item.itemId);
                        if (pharm == null) return const SizedBox.shrink();

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFEFF6FF),
                              child: Icon(Icons.local_pharmacy, color: Color(0xFF1D4ED8)),
                            ),
                            title: Text(pharm.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('${pharm.address} • ${pharm.openingHours}'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => PharmacyDetailScreen(
                                    pharmacy: pharm,
                                    authService: authService,
                                    dbService: dbService,
                                    locationService: locationService,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      }
                    },
                  ),

            // Tab 2: My Reservations
            myReservations.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.receipt_long_outlined, size: 54, color: Colors.grey),
                          const SizedBox(height: 12),
                          Text(
                            isAm ? 'ምንም የመድኃኒት ቦታ ማስያዝ የለም' : 'No Medicine Reservations Yet',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isAm
                                ? 'መድኃኒቶችን ሲፈልጉ "Reserve" በመጫን ከተመረጠ ፋርማሲ ማስያዝ ይችላሉ።'
                                : 'Open any medicine listing and tap Reserve to hold stock at a participating pharmacy.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: myReservations.length,
                    itemBuilder: (context, index) {
                      final res = myReservations[index];
                      final med = dbService.getMedicine(res.medicineId);
                      final pharm = dbService.getPharmacy(res.pharmacyId);
                      final color = _statusColor(res.status);
                      final canCancel = res.status == ReservationStatus.pending ||
                          res.status == ReservationStatus.accepted;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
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
                                      '${med?.genericName ?? "Medicine"} (${res.quantity}x)',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: color.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      res.status.displayName(isAmharic: isAm),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                pharm?.name ?? 'Pharmacy',
                                style: const TextStyle(fontSize: 13, color: Color(0xFF0F766E)),
                              ),
                              if (res.unitPrice != null)
                                Text(
                                  'Estimated Total: ETB ${(res.unitPrice! * res.quantity).toStringAsFixed(2)}',
                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                                ),
                              if (canCancel) ...[
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: OutlinedButton(
                                    onPressed: () {
                                      dbService.updateReservationStatus(
                                        reservationId: res.id,
                                        newStatus: ReservationStatus.cancelled,
                                        actingUser: user,
                                      );
                                    },
                                    child: Text(isAm ? 'ሰርዝ' : 'Cancel Reservation'),
                                  ),
                                ),
                              ],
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
