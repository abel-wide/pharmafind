import 'package:flutter/material.dart';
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

  @override
  Widget build(BuildContext context) {
    final user = authService.currentUser;
    final savedItems = dbService.getSavedItemsForUser(user.id);
    final locationService = LocationService();
    final lang = LanguageService();

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.t('saved_items_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: savedItems.isEmpty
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
                      lang.isAmharic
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
    );
  }
}
