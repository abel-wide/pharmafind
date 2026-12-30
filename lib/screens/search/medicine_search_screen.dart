import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/location_service.dart';
import '../../services/language_service.dart';
import '../../models/listing_model.dart';
import '../../widgets/disclaimer_banner.dart';
import 'medicine_detail_screen.dart';

class MedicineSearchScreen extends StatefulWidget {
  final AuthService authService;
  final DatabaseService dbService;
  final LocationService locationService;
  final String initialQuery;
  final String? initialCategory;

  const MedicineSearchScreen({
    super.key,
    required this.authService,
    required this.dbService,
    required this.locationService,
    this.initialQuery = '',
    this.initialCategory,
  });

  @override
  State<MedicineSearchScreen> createState() => _MedicineSearchScreenState();
}

class _MedicineSearchScreenState extends State<MedicineSearchScreen> {
  late TextEditingController _searchController;
  String _selectedDosageForm = 'All Forms';
  String _selectedCategory = 'All Categories';
  late String _selectedArea;

  final List<String> _dosageForms = [
    'All Forms',
    'Tablet',
    'Capsule',
    'Inhaler',
    'Syrup',
    'Suspension',
  ];

  final List<String> _categories = [
    'All Categories',
    'Antibiotics',
    'Analgesics',
    'Antidiabetic',
    'Respiratory',
    'Gastrointestinal',
    'Antihistamine',
    'Cardiovascular',
  ];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
    _selectedArea = widget.locationService.currentSelectedArea;
    if (widget.initialCategory != null) {
      _selectedCategory = widget.initialCategory!;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService();
    final query = _searchController.text.trim();
    final matchingMedicines = widget.dbService.searchMedicines(
      query: query,
      dosageForm: _selectedDosageForm,
      category: _selectedCategory,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.t('search_medicines'), style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          // Search Input Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.white,
            child: TextField(
              controller: _searchController,
              autofocus: widget.initialQuery.isEmpty,
              decoration: InputDecoration(
                hintText: lang.t('search_field_hint'),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF0F766E)),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey.shade100,
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),

          // Filters Bar: Area & Dosage Form
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                // Manual Area Filter (FR-16)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedArea,
                        isExpanded: true,
                        icon: const Icon(Icons.location_on, size: 16, color: Color(0xFF0F766E)),
                        style: const TextStyle(fontSize: 12, color: Colors.black87),
                        items: widget.locationService.availableAreas.map((area) {
                          return DropdownMenuItem(
                            value: area,
                            child: Text(
                              widget.locationService.localizedArea(
                                area,
                                isAmharic: LanguageService().isAmharic,
                              ),
                            ),
                          );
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
                ),
                const SizedBox(width: 8),
                // Dosage Form Filter (FR-13)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedDosageForm,
                        isExpanded: true,
                        icon: const Icon(Icons.filter_list, size: 16, color: Color(0xFF0F766E)),
                        style: const TextStyle(fontSize: 12, color: Colors.black87),
                        items: _dosageForms.map((form) {
                          return DropdownMenuItem(value: form, child: Text(form));
                        }).toList(),
                        onChanged: (form) {
                          if (form != null) {
                            setState(() {
                              _selectedDosageForm = form;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Category Chips Selector
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final cat = _categories[idx];
                final isSelected = cat == _selectedCategory;
                return ChoiceChip(
                  label: Text(cat, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : Colors.black87)),
                  selected: isSelected,
                  selectedColor: const Color(0xFF0F766E),
                  backgroundColor: Colors.grey.shade100,
                  onSelected: (_) {
                    setState(() {
                      _selectedCategory = cat;
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 6),

          // Informational Notice
          const MedicalDisclaimerBanner(compact: true),

          // Search Results Counter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  lang.isAmharic
                      ? '${matchingMedicines.length} ተዛማጅ መድኃኒቶች ተገኝተዋል'
                      : 'Found ${matchingMedicines.length} matching ${matchingMedicines.length == 1 ? "medicine" : "medicines"}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade700,
                  ),
                ),
                if (_selectedArea != 'All Areas')
                  Chip(
                    label: Text(_selectedArea, style: const TextStyle(fontSize: 10)),
                    backgroundColor: const Color(0xFFCCFBF1),
                    deleteIcon: const Icon(Icons.close, size: 12),
                    onDeleted: () {
                      setState(() {
                        _selectedArea = 'All Areas';
                        widget.locationService.setSelectedArea('All Areas');
                      });
                    },
                    padding: EdgeInsets.zero,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
              ],
            ),
          ),

          // Search Results or Empty State
          Expanded(
            child: matchingMedicines.isEmpty
                ? EmptySearchDisclaimer(query: query.isEmpty ? 'selected filters' : query)
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    itemCount: matchingMedicines.length,
                    itemBuilder: (context, index) {
                      final med = matchingMedicines[index];
                      final listings = widget.dbService.getActiveListingsForMedicine(
                        med.id,
                        areaFilter: _selectedArea,
                      );

                      final availableCount = listings.where(
                        (l) => l['listing'].status == AvailabilityStatus.available,
                      ).length;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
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
                                builder: (_) => MedicineDetailScreen(
                                  medicine: med,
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
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.medication,
                                        color: Color(0xFF0F766E),
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            med.genericName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                            ),
                                          ),
                                          Text(
                                            'Brand: ${med.brandName} (${med.strength})',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: Color(0xFF0F766E),
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${med.dosageForm} • Mfg: ${med.manufacturer}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 20),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          availableCount > 0
                                              ? Icons.check_circle
                                              : Icons.info_outline,
                                          size: 16,
                                          color: availableCount > 0
                                              ? const Color(0xFF0F766E)
                                              : const Color(0xFFB45309),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          availableCount > 0
                                              ? '$availableCount ${availableCount == 1 ? "pharmacy" : "pharmacies"} report available'
                                              : (listings.isEmpty
                                                  ? 'No listings in $_selectedArea'
                                                  : '${listings.length} listings (check status)'),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: availableCount > 0
                                                ? const Color(0xFF0F766E)
                                                : const Color(0xFFB45309),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Row(
                                      children: [
                                        Text(
                                          'View Details',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF0F766E),
                                          ),
                                        ),
                                        Icon(Icons.arrow_forward_ios, size: 12, color: Color(0xFF0F766E)),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
