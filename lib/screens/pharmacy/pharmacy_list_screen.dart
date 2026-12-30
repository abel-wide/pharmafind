import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../models/pharmacy_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/location_service.dart';
import '../../services/language_service.dart';
import '../../widgets/custom_dropdown.dart';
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
  Pharmacy? _selectedMapPharmacy;

  @override
  void initState() {
    super.initState();
    _selectedArea = widget.locationService.currentSelectedArea;
  }

  String _compassDirection(double fromLat, double fromLon, double toLat, double toLon, bool isAm) {
    final dLat = toLat - fromLat;
    final dLon = toLon - fromLon;
    final angle = (atan2(dLon, dLat) * 180 / pi + 360) % 360;
    if (angle >= 337.5 || angle < 22.5) return isAm ? 'ሰሜን (North)' : 'North';
    if (angle < 67.5) return isAm ? 'ሰሜን-ምስራቅ (NE)' : 'Northeast';
    if (angle < 112.5) return isAm ? 'ምስራቅ (East)' : 'East';
    if (angle < 157.5) return isAm ? 'ደቡብ-ምስራቅ (SE)' : 'Southeast';
    if (angle < 202.5) return isAm ? 'ደቡብ (South)' : 'South';
    if (angle < 247.5) return isAm ? 'ደቡብ-ምዕራብ (SW)' : 'Southwest';
    if (angle < 292.5) return isAm ? 'ምዕራብ (West)' : 'West';
    return isAm ? 'ሰሜን-ምዕራብ (NW)' : 'Northwest';
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService();
    final isAm = lang.isAmharic;
    // FR-06: Only approved and active pharmacy profiles appear in public search results
    final pharmacies = widget.dbService.getActivePharmacies(areaFilter: _selectedArea);

    if (_selectedMapPharmacy != null && !pharmacies.any((p) => p.id == _selectedMapPharmacy!.id)) {
      _selectedMapPharmacy = pharmacies.isNotEmpty ? pharmacies.first : null;
    } else if (_selectedMapPharmacy == null && pharmacies.isNotEmpty) {
      _selectedMapPharmacy = pharmacies.first;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.t('pharmacies_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          TextButton.icon(
            icon: Icon(_isMapView ? Icons.view_list : Icons.map_outlined, size: 18),
            label: Text(
              _isMapView ? (isAm ? 'ዝርዝር' : 'List') : (isAm ? 'ካርታ' : 'Map'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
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
                  child: CustomDropdown<String>(
                    value: _selectedArea,
                    leadingIcon: Icons.location_city_rounded,
                    headerTitle: LanguageService().t('select_area'),
                    headerSubtitle: LanguageService().isAmharic
                        ? 'የአዲስ አበባ ክፍለ ከተማ ይምረጡ'
                        : 'Addis Ababa Sub-City',
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    options: widget.locationService.availableAreas.map((area) {
                      return CustomDropdownOption<String>(
                        value: area,
                        label: widget.locationService.localizedArea(
                          area,
                          isAmharic: LanguageService().isAmharic,
                        ),
                        icon: area == 'All Areas'
                            ? Icons.public_rounded
                            : Icons.location_on_outlined,
                      );
                    }).toList(),
                    onChanged: (area) {
                      setState(() {
                        _selectedArea = area;
                        widget.locationService.setSelectedArea(area);
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: _isMapView
                ? _buildInteractiveMap(pharmacies, isAm)
                : _buildPharmacyList(pharmacies, isAm),
          ),
        ],
      ),
    );
  }

  Widget _buildPharmacyList(List<Pharmacy> pharmacies, bool isAm) {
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
                isAm
                    ? 'በ"$_selectedArea" ውስጥ የተመዘገበ ፋርማሲ አልተገኘም'
                    : 'No participating pharmacies found in "$_selectedArea"',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    _selectedArea = 'All Areas';
                    widget.locationService.setSelectedArea('All Areas');
                  });
                },
                child: Text(isAm ? 'ሁሉንም አካባቢዎች አሳይ' : 'Show All Areas'),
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
        final listings = widget.dbService.getListingsForPharmacy(pharm.id);
        final distance = widget.locationService.formatDistance(pharm.latitude, pharm.longitude);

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
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFCCFBF1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: SvgPicture.asset(
                          'assets/icons/pharmacy_pin.svg',
                          width: 26,
                          height: 26,
                        ),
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
                            const SizedBox(height: 2),
                            Text(
                              'GPS: ${pharm.latitude.toStringAsFixed(4)}, ${pharm.longitude.toStringAsFixed(4)}',
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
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
                      Expanded(
                        child: Text(
                          pharm.openingHours,
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () {
                          setState(() {
                            _selectedMapPharmacy = pharm;
                            _isMapView = true;
                          });
                        },
                        icon: const Icon(Icons.directions, size: 15),
                        label: Text(
                          isAm ? 'ካርታ እና አቅጣጫ' : 'Map & Directions',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  if (pharm.services.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        ...pharm.services.take(3).map((s) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(s, style: const TextStyle(fontSize: 10, color: Colors.black87)),
                          );
                        }),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFCCFBF1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isAm ? '${listings.length} መድኃኒቶች' : '${listings.length} medicines',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F766E),
                            ),
                          ),
                        ),
                      ],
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

  /// Interactive Coordinate Map with Exact Pharmacy Pins & Turn-by-Turn Route Line (UC-03)
  Widget _buildInteractiveMap(List<Pharmacy> pharmacies, bool isAm) {
    if (pharmacies.isEmpty) {
      return Center(
        child: Text(isAm ? 'በዚህ አካባቢ ፋርማሲ የለም' : 'No pharmacies in selected area'),
      );
    }

    final userLat = widget.locationService.deviceLatitude;
    final userLon = widget.locationService.deviceLongitude;

    // Bounding box covering Addis Ababa seed coordinates + user location
    double minLat = userLat;
    double maxLat = userLat;
    double minLon = userLon;
    double maxLon = userLon;
    for (final p in pharmacies) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLon) minLon = p.longitude;
      if (p.longitude > maxLon) maxLon = p.longitude;
    }
    const pad = 0.008;
    minLat -= pad;
    maxLat += pad;
    minLon -= pad;
    maxLon += pad;

    Offset project(double lat, double lon, Size size) {
      final nx = (lon - minLon) / (maxLon - minLon);
      final ny = 1.0 - (lat - minLat) / (maxLat - minLat);
      return Offset(nx * size.width, ny * size.height);
    }

    final selected = _selectedMapPharmacy ?? pharmacies.first;
    final distKm = widget.locationService.calculateDistance(selected.latitude, selected.longitude);
    final distText = widget.locationService.formatDistance(selected.latitude, selected.longitude);
    final bearing = _compassDirection(userLat, userLon, selected.latitude, selected.longitude, isAm);
    final driveMin = max(2, (distKm * 3).round());
    final walkMin = max(3, (distKm * 12).round());

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final mapSize = Size(constraints.maxWidth, constraints.maxHeight);
              final userPoint = project(userLat, userLon, mapSize);
              final targetPoint = project(selected.latitude, selected.longitude, mapSize);

              return Stack(
                children: [
                  // Custom Painted Road Grid & Direction Route Line
                  CustomPaint(
                    size: mapSize,
                    painter: _CoordinateMapPainter(
                      userPoint: userPoint,
                      targetPoint: targetPoint,
                    ),
                  ),

                  // Customer ("You") GPS Pin
                  Positioned(
                    left: userPoint.dx - 18,
                    top: userPoint.dy - 18,
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1D4ED8),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
                          ),
                          child: const Icon(Icons.my_location, color: Colors.white, size: 14),
                        ),
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1D4ED8),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isAm ? 'እርስዎ' : 'You',
                            style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Exact Pharmacy Pins
                  ...pharmacies.map((pharm) {
                    final pt = project(pharm.latitude, pharm.longitude, mapSize);
                    final isSelected = pharm.id == selected.id;
                    return Positioned(
                      left: pt.dx - (isSelected ? 22 : 16),
                      top: pt.dy - (isSelected ? 40 : 30),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedMapPharmacy = pharm;
                          });
                        },
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: isSelected ? const Color(0xFF0F766E) : Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: const Color(0xFF0F766E),
                                  width: isSelected ? 1.5 : 1,
                                ),
                                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
                              ),
                              child: Text(
                                pharm.name.split(' ').take(2).join(' '),
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected ? Colors.white : const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            SvgPicture.asset(
                              'assets/icons/pharmacy_pin.svg',
                              width: isSelected ? 36 : 28,
                              height: isSelected ? 36 : 28,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  // Top Coordinate Overlay Badge
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        isAm
                            ? 'የእርስዎ ቦታ: ${userLat.toStringAsFixed(4)}, ${userLon.toStringAsFixed(4)}'
                            : 'Your GPS: ${userLat.toStringAsFixed(4)}, ${userLon.toStringAsFixed(4)}',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),

        // Selected Pharmacy Exact Location & Directions Panel
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Colors.grey.shade300)),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, -2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SvgPicture.asset('assets/icons/pharmacy_pin.svg', width: 26, height: 26),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selected.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                        ),
                        Text(
                          '${selected.address} (${selected.area})',
                          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCCFBF1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      distText,
                      style: const TextStyle(
                        color: Color(0xFF0F766E),
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAm
                          ? 'አቅጣጫ: ወደ $bearing • ~$driveMin ደቂቃ በመኪና / ~$walkMin ደቂቃ በእግር'
                          : 'Direction: Head $bearing • ~$driveMin min drive / ~$walkMin min walk',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAm
                          ? 'ትክክለኛ ኮኦርዲኔት: ${selected.latitude.toStringAsFixed(5)}, ${selected.longitude.toStringAsFixed(5)} • ስልክ: ${selected.phone}'
                          : 'Exact Coordinates: ${selected.latitude.toStringAsFixed(5)}, ${selected.longitude.toStringAsFixed(5)} • Tel: ${selected.phone}',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade800),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PharmacyDetailScreen(
                              pharmacy: selected,
                              authService: widget.authService,
                              dbService: widget.dbService,
                              locationService: widget.locationService,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.storefront, size: 17),
                      label: Text(
                        isAm ? 'ዝርዝር እና መድኃኒቶችን እይ' : 'View Inventory & Details',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CoordinateMapPainter extends CustomPainter {
  final Offset userPoint;
  final Offset targetPoint;

  _CoordinateMapPainter({
    required this.userPoint,
    required this.targetPoint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Soft map background
    final bgPaint = Paint()..color = const Color(0xFFECF3F1);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Street grid lines
    final gridPaint = Paint()
      ..color = const Color(0xFFD5E3DF)
      ..strokeWidth = 1.0;

    for (double x = 0; x < size.width; x += 36) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 36) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Major arterial roads
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, size.height * 0.45), Offset(size.width, size.height * 0.55), roadPaint);
    canvas.drawLine(Offset(size.width * 0.42, 0), Offset(size.width * 0.52, size.height), roadPaint);

    // Direction route line from customer GPS to selected pharmacy
    final routeShadow = Paint()
      ..color = const Color(0xFF1D4ED8).withValues(alpha: 0.25)
      ..strokeWidth = 8.0
      ..strokeCap = StrokeCap.round;
    final routePaint = Paint()
      ..color = const Color(0xFF1D4ED8)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final midPoint = Offset(targetPoint.dx, userPoint.dy);
    final path = Path()
      ..moveTo(userPoint.dx, userPoint.dy)
      ..lineTo(midPoint.dx, midPoint.dy)
      ..lineTo(targetPoint.dx, targetPoint.dy);

    canvas.drawPath(path, routeShadow);
    canvas.drawPath(path, routePaint);
  }

  @override
  bool shouldRepaint(covariant _CoordinateMapPainter oldDelegate) {
    return oldDelegate.userPoint != userPoint || oldDelegate.targetPoint != targetPoint;
  }
}
