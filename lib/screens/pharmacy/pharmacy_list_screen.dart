import 'package:flutter/material.dart';
import '../../models/pharmacy_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/location_service.dart';
import '../../services/language_service.dart';
import 'pharmacy_detail_screen.dart';

class PharmacyListScreen extends StatefulWidget {
  final AuthService authService;
  final DatabaseService dbService;
  final LocationService locationService;

  const PharmacyListScreen({
    super.key,
    required this.authService,
    required this.dbService,
    required this.locationService,
  });

  @override
  State<PharmacyListScreen> createState() => _PharmacyListScreenState();
}

class _PharmacyListScreenState extends State<PharmacyListScreen> {
  bool _isMapView = false;
  late String _selectedArea;

  @override
  void initState() {
    super.initState();
    _selectedArea = widget.locationService.currentSelectedArea;
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService();
    // FR-06: Only approved and active pharmacy profiles appear in public search results
    final pharmacies = widget.dbService.getActivePharmacies(areaFilter: _selectedArea);

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.t('pharmacies_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(_isMapView ? Icons.view_list : Icons.map_outlined),
            tooltip: _isMapView
                ? (lang.isAmharic ? 'ወደ ዝርዝር ቀይር' : 'Switch to List')
                : (lang.isAmharic ? 'ወደ ካርታ እይታ ቀይር' : 'Switch to Map View'),
            onPressed: () {
              setState(() {
                _isMapView = !_isMapView;
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Area Filter Bar (FR-16)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.white,
            child: Row(
              children: [
                const Icon(Icons.location_on, size: 18, color: Color(0xFF0F766E)),
                const SizedBox(width: 8),
                Text('${lang.t('select_area')}: ', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedArea,
                      isExpanded: true,
                      style: const TextStyle(fontSize: 13, color: Colors.black87),
                      items: widget.locationService.availableAreas.map((area) {
                        return DropdownMenuItem(value: area, child: Text(area));
                      }).toList(),
                      onChanged: (area) {
                        if (area != null) {
                          setState(() {
                            _selectedArea = area;
                            widget.locationService.setSelectedArea(area);
                          });
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: _isMapView
                ? _buildSimulatedMap(pharmacies)
                : _buildPharmacyList(pharmacies),
          ),
        ],
      ),
    );
  }

  Widget _buildPharmacyList(List<Pharmacy> pharmacies) {
    if (pharmacies.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.storefront, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              Text(
                'No participating pharmacies found in "$_selectedArea"',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Try selecting "All Areas" to view other participating locations.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: pharmacies.length,
      itemBuilder: (context, index) {
        final pharm = pharmacies[index];
        final distance = widget.locationService.formatDistance(pharm.latitude, pharm.longitude);
        final listings = widget.dbService.getListingsForPharmacy(pharm.id);

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PharmacyDetailScreen(
                    pharmacy: pharm,
                    authService: widget.authService,
                    dbService: widget.dbService,
                    locationService: widget.locationService,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFCCFBF1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.local_pharmacy, color: Color(0xFF0F766E), size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pharm.name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${pharm.area} • $distance',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF0F766E), fontWeight: FontWeight.w600),
                            ),
                            Text(
                              pharm.address,
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(pharm.openingHours, style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
                      const Spacer(),
                      Text(
                        '${listings.length} medicines listed',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey),
                      ),
                    ],
                  ),
                  if (pharm.services.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: pharm.services.take(3).map((s) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(s, style: const TextStyle(fontSize: 10, color: Colors.black87)),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Simulated Interactive Map (Section 3.9 External Services & UC-03)
  Widget _buildSimulatedMap(List<Pharmacy> pharmacies) {
    return Container(
      color: const Color(0xFFE2E8F0),
      child: Stack(
        children: [
          // Stylized map grid background
          Center(
            child: Opacity(
              opacity: 0.15,
              child: Image.network(
                'https://picsum.photos/800/800',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.map, size: 200, color: Colors.grey),
              ),
            ),
          ),
          // Interactive Map Pins
          ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pharmacies.length,
            itemBuilder: (context, index) {
              final pharm = pharmacies[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                child: Material(
                  elevation: 2,
                  borderRadius: BorderRadius.circular(10),
                  child: ListTile(
                    tileColor: Colors.white,
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFF0F766E),
                      child: Icon(Icons.pin_drop, color: Colors.white, size: 20),
                    ),
                    title: Text(pharm.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Text('Coordinates: ${pharm.latitude.toStringAsFixed(4)}, ${pharm.longitude.toStringAsFixed(4)}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PharmacyDetailScreen(
                            pharmacy: pharm,
                            authService: widget.authService,
                            dbService: widget.dbService,
                            locationService: widget.locationService,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Color(0xFF0F766E)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tap any pharmacy pin above to view live inventory and directions.',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
