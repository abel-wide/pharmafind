import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/location_service.dart';
import '../../services/language_service.dart';
import '../../models/listing_model.dart';
import '../../widgets/custom_dropdown.dart';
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
  late final TextEditingController _searchController =
      TextEditingController(text: widget.initialQuery);
  final ScrollController _categoryScrollController = ScrollController();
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
    'Painkillers',
    'Vitamins & Supplements',
    'Antihypertensive Drugs',
    'Skin Care Medicines',
    'Eye & Ear Drops',
    'First Aid Medicines',
    'Other Medicines',
  ];

  @override
  void initState() {
    super.initState();
    _selectedArea = widget.locationService.currentSelectedArea;
    if (widget.initialCategory != null) {
      _selectedCategory = widget.initialCategory!;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _categoryScrollController.dispose();
    super.dispose();
  }

  void _scrollCategories(double delta) {
    if (!_categoryScrollController.hasClients) return;
    final pos = _categoryScrollController.position;
    final target = (_categoryScrollController.offset + delta)
        .clamp(0.0, pos.maxScrollExtent);
    _categoryScrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
    );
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
                  child: CustomDropdown<String>(
                    value: _selectedArea,
                    leadingIcon: Icons.location_on_outlined,
                    headerTitle: LanguageService().t('select_area'),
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
                const SizedBox(width: 8),
                // Dosage Form Filter (FR-13)
                Expanded(
                  child: CustomDropdown<String>(
                    value: _selectedDosageForm,
                    leadingIcon: Icons.medication_outlined,
                    headerTitle: LanguageService().isAmharic
                        ? 'የመድኃኒት ዓይነት'
                        : 'Dosage Form',
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    options: _dosageForms.map((form) {
                      return CustomDropdownOption<String>(
                        value: form,
                        label: form,
                        icon: Icons.filter_list_rounded,
                      );
                    }).toList(),
                    onChanged: (form) {
                      setState(() {
                        _selectedDosageForm = form;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),

          // Category Chips Selector with visible horizontal Scrollbar & arrows
          SizedBox(
            height: 50,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded, size: 20),
                  color: const Color(0xFF0F766E),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 36),
                  tooltip: 'Scroll left',
                  onPressed: () => _scrollCategories(-180),
                ),
                Expanded(
                  child: Scrollbar(
                    controller: _categoryScrollController,
                    thumbVisibility: true,
                    thickness: 4,
                    radius: const Radius.circular(4),
                    child: ListView.separated(
                      controller: _categoryScrollController,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(left: 4, right: 4, bottom: 10),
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
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded, size: 20),
                  color: const Color(0xFF0F766E),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 36),
                  tooltip: 'Scroll right',
                  onPressed: () => _scrollCategories(180),
                ),
              ],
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
