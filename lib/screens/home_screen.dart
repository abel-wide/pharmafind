import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/location_service.dart';
import '../services/language_service.dart';
import '../models/user_model.dart';
import '../models/listing_model.dart';
import '../widgets/custom_dropdown.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/notifications_sheet.dart';
import 'search/medicine_search_screen.dart';
import 'search/medicine_detail_screen.dart';
import 'pharmacy/pharmacy_list_screen.dart';
import 'pharmacy/pharmacy_detail_screen.dart';
import 'rep/pharmacy_dashboard_screen.dart';
import 'rep/pharmacy_registration_screen.dart';
import 'admin/admin_dashboard_screen.dart';
import 'reviewer/content_review_screen.dart';
import 'customer/saved_items_screen.dart';
import 'splash_welcome_screen.dart';

class HomeScreen extends StatefulWidget {
  final AuthService authService;
  final DatabaseService dbService;
  final LocationService locationService;

  const HomeScreen({
    super.key,
    required this.authService,
    required this.dbService,
    required this.locationService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _categoryScrollController = ScrollController();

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

  void _navigateToSearch({String initialQuery = '', String? category}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MedicineSearchScreen(
          authService: widget.authService,
          dbService: widget.dbService,
          locationService: widget.locationService,
          initialQuery: initialQuery,
          initialCategory: category,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authService.currentUser;
    final activePharmacies = widget.dbService.getActivePharmacies();
    final allMedicines = widget.dbService.medicines;
    final lang = LanguageService();
    final isNarrow = MediaQuery.sizeOf(context).width < 360;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: isNarrow ? 8 : 16,
        title: Row(
          children: [
            SvgPicture.asset(
              'assets/icons/pharmafind_logo.svg',
              width: isNarrow ? 26 : 32,
              height: isNarrow ? 26 : 32,
            ),
            SizedBox(width: isNarrow ? 6 : 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lang.t('app_name'),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isNarrow ? 15 : 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    lang.t('app_subtitle'),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Manual Area Selector (FR-16) using CustomDropdown
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isNarrow ? 108 : 150),
              child: CustomDropdown<String>(
                value: widget.locationService.currentSelectedArea,
                expand: false,
                leadingIcon: Icons.location_on,
                headerTitle: lang.t('select_area'),
                headerSubtitle: lang.isAmharic
                    ? 'የአዲስ አበባ ክፍለ ከተማ ይምረጡ'
                    : 'Choose Addis Ababa Sub-City',
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                borderRadius: 10,
                backgroundColor: const Color(0xFFF0FDFA),
                borderColor: const Color(0xFF99F6E4),
                options: widget.locationService.availableAreas.map((area) {
                  return CustomDropdownOption<String>(
                    value: area,
                    label: widget.locationService
                        .localizedArea(area, isAmharic: lang.isAmharic),
                    icon: area == 'All Areas'
                        ? Icons.public_rounded
                        : Icons.location_on_outlined,
                  );
                }).toList(),
                onChanged: (area) {
                  setState(() {
                    widget.locationService.setSelectedArea(area);
                  });
                  final label = widget.locationService
                      .localizedArea(area, isAmharic: lang.isAmharic);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${lang.t('area_filtered_to')} $label'),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                },
              ),
            ),
          ),
          // In-App Notifications Bell
          Builder(
            builder: (context) {
              final unread = widget.dbService.getUnreadNotificationCount(user);
              return IconButton(
                tooltip: lang.isAmharic ? 'ማሳወቂያዎች' : 'Notifications',
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(Icons.notifications_outlined),
                ),
                onPressed: () {
                  NotificationsSheet.show(
                    context,
                    user: user,
                    dbService: widget.dbService,
                  );
                },
              );
            },
          ),
          // Saved Items shortcut for registered customers
          if (widget.authService.canBookmarkOrReport)
            IconButton(
              tooltip: lang.t('saved_tooltip'),
              icon: const Icon(Icons.bookmark_border_rounded),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SavedItemsScreen(
                      authService: widget.authService,
                      dbService: widget.dbService,
                    ),
                  ),
                );
              },
            ),
          // About PharmaFind screen button
          IconButton(
            tooltip: lang.t('about_tooltip'),
            icon: const Icon(Icons.info_outline_rounded, color: Color(0xFF0F766E)),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const SplashWelcomeScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {});
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Detailed System Header Banner (Logo, Name, Network Stats, Location)
              _buildDetailedHeader(lang, activePharmacies.length, allMedicines.length),

              // Medical Disclaimer Banner (Mandatory per section 1.1 & 3.14)
              const MedicalDisclaimerBanner(),

              // Search Box Header
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F766E), Color(0xFF115E59)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F766E).withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lang.t('find_essential_medicines'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lang.t('search_hero_sub'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () => _navigateToSearch(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search, color: Color(0xFF0F766E)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                lang.t('search_hint_short'),
                                style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFCCFBF1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                lang.t('search_btn'),
                                style: const TextStyle(
                                  color: Color(0xFF0F766E),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Role Specific Action Shortcuts
              _buildRoleSpecificShortcuts(context, user),

              // Categories Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        lang.t('medicine_categories'),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _navigateToSearch(),
                      child: Text(lang.t('view_all'), style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 52,
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left_rounded, size: 20),
                      color: const Color(0xFF0F766E),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 30, minHeight: 36),
                      tooltip: 'Scroll left',
                      onPressed: () => _scrollCategories(-180),
                    ),
                    Expanded(
                      child: Scrollbar(
                        controller: _categoryScrollController,
                        thumbVisibility: true,
                        thickness: 4,
                        radius: const Radius.circular(4),
                        child: ListView(
                          controller: _categoryScrollController,
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.only(left: 4, right: 4, bottom: 10),
                          children: [
                            _buildCategoryChip('Antibiotics', Icons.biotech),
                            _buildCategoryChip('Analgesics', Icons.healing),
                            _buildCategoryChip('Antidiabetic', Icons.bloodtype),
                            _buildCategoryChip('Respiratory', Icons.air),
                            _buildCategoryChip('Gastrointestinal', Icons.medication),
                            _buildCategoryChip('Antihistamine', Icons.shield),
                            _buildCategoryChip('Cardiovascular', Icons.favorite),
                            _buildCategoryChip('Painkillers', Icons.health_and_safety_outlined),
                            _buildCategoryChip('Vitamins & Supplements', Icons.wb_sunny_outlined),
                            _buildCategoryChip('Antihypertensive Drugs', Icons.monitor_heart_outlined),
                            _buildCategoryChip('Skin Care Medicines', Icons.spa_outlined),
                            _buildCategoryChip('Eye & Ear Drops', Icons.visibility_outlined),
                            _buildCategoryChip('First Aid Medicines', Icons.medical_services_outlined),
                            _buildCategoryChip('Other Medicines', Icons.category_outlined),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded, size: 20),
                      color: const Color(0xFF0F766E),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 30, minHeight: 36),
                      tooltip: 'Scroll right',
                      onPressed: () => _scrollCategories(180),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Commonly Searched Essential Medicines
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        lang.t('common_medicines'),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _navigateToSearch(),
                      child: Text(lang.t('browse_full_list'), style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),

              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: allMedicines.take(4).length,
                itemBuilder: (context, index) {
                  final med = allMedicines[index];
                  final listings = widget.dbService.getActiveListingsForMedicine(med.id);
                  final availableCount = listings.where(
                    (l) => l['listing'].status == AvailabilityStatus.available,
                  ).length;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    elevation: 0.5,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      title: Text(
                        '${med.genericName} (${med.brandName})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 2),
                          Text(
                            '${med.strength} • ${med.dosageForm} • ${med.manufacturer}',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                availableCount > 0 ? Icons.check_circle : Icons.info_outline,
                                size: 14,
                                color: availableCount > 0 ? const Color(0xFF0F766E) : Colors.orange,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  availableCount > 0
                                      ? (lang.isAmharic
                                          ? 'በ$availableCount ተሳታፊ ፋርማሲዎች እንደሚገኝ ሪፖርት ተደርጓል'
                                          : 'Reported available at $availableCount participating ${availableCount == 1 ? "pharmacy" : "pharmacies"}')
                                      : (lang.isAmharic
                                          ? 'የአሁኑን ሁኔታ ለማየት ዝርዝሩን ይመልከቱ'
                                          : 'Check listings for current status'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: availableCount > 0 ? const Color(0xFF0F766E) : Colors.grey.shade800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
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
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              // Participating Pharmacies Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        lang.t('participating_pharmacies'),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PharmacyListScreen(
                              authService: widget.authService,
                              dbService: widget.dbService,
                              locationService: widget.locationService,
                            ),
                          ),
                        );
                      },
                      child: Text(lang.t('see_map_list'), style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),

              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: activePharmacies.take(3).length,
                itemBuilder: (context, index) {
                  final pharm = activePharmacies[index];
                  final listings = widget.dbService.getListingsForPharmacy(pharm.id);
                  final distance = widget.locationService.formatDistance(pharm.latitude, pharm.longitude);

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    elevation: 0.5,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFCCFBF1),
                        child: Icon(Icons.storefront, color: Color(0xFF0F766E)),
                      ),
                      title: Text(
                        pharm.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${pharm.area} • $distance', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                          Text(pharm.openingHours, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                        ],
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          lang.isAmharic ? '${listings.length} መድኃኒቶች' : '${listings.length} items',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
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
                  );
                },
              ),

              const SizedBox(height: 24),

              // Clear System Footer
              _buildFooter(context, lang),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailedHeader(LanguageService lang, int pharmacyCount, int medicineCount) {
    final isAm = lang.isAmharic;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/icons/pharmafind_logo.svg',
            width: 48,
            height: 48,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lang.t('app_name'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Text(
                  lang.t('welcome_subtitle'),
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _headerBadge(
                      icon: 'assets/icons/verified_shield.svg',
                      label: isAm ? '$pharmacyCount የተረጋገጡ ፋርማሲዎች' : '$pharmacyCount Verified Pharmacies',
                    ),
                    _headerBadge(
                      icon: 'assets/icons/medicine_pill.svg',
                      label: isAm ? '$medicineCount መድኃኒቶች' : '$medicineCount Medicines',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerBadge({required String icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(icon, width: 13, height: 13),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0F766E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context, LanguageService lang) {
    final isAm = lang.isAmharic;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      color: const Color(0xFF0F172A),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/icons/pharmafind_logo.svg',
                width: 34,
                height: 34,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lang.t('app_name'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      lang.t('app_subtitle'),
                      style: const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _footerLink(
                label: lang.t('nav_medicines'),
                onTap: () => _navigateToSearch(),
              ),
              _footerLink(
                label: lang.t('nav_pharmacies'),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PharmacyListScreen(
                        authService: widget.authService,
                        dbService: widget.dbService,
                        locationService: widget.locationService,
                      ),
                    ),
                  );
                },
              ),
              _footerLink(
                label: lang.t('register_btn'),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PharmacyRegistrationScreen(
                        authService: widget.authService,
                        dbService: widget.dbService,
                        locationService: widget.locationService,
                      ),
                    ),
                  );
                },
              ),
              _footerLink(
                label: lang.t('about_title'),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SplashWelcomeScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          const Divider(color: Colors.white24, height: 22),
          Text(
            isAm
                ? '© 2026 መድኃኒት መፈለጊያ (PharmaFind) • አዲስ አበባ፣ ኢትዮጵያ። ለመረጃ እና ለፋርማሲ አቅጣጫ ብቻ።'
                : '© 2026 PharmaFind • Addis Ababa, Ethiopia. Pharmacy discovery & availability platform only.',
            style: const TextStyle(color: Colors.white60, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _footerLink({required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF5EEAD4),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChip(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        avatar: Icon(icon, size: 14, color: const Color(0xFF0F766E)),
        label: Text(title, style: const TextStyle(fontSize: 12)),
        backgroundColor: Colors.white,
        side: BorderSide(color: Colors.grey.shade300),
        onPressed: () => _navigateToSearch(category: title),
      ),
    );
  }

  Widget _buildRoleSpecificShortcuts(BuildContext context, User user) {
    final lang = LanguageService();
    if (user.isAdmin) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: Row(
          children: [
            const Icon(Icons.admin_panel_settings, color: Color(0xFFB91C1C)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lang.t('admin_portal'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF991B1B)),
                  ),
                  Text(
                    lang.t('admin_portal_sub'),
                    style: const TextStyle(fontSize: 11, color: Color(0xFF7F1D1D)),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB91C1C),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AdminDashboardScreen(
                      authService: widget.authService,
                      dbService: widget.dbService,
                    ),
                  ),
                );
              },
              child: Text(lang.t('nav_admin'), style: const TextStyle(fontSize: 11)),
            ),
          ],
        ),
      );
    }

    if (user.isPharmacyRep) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFBBF7D0)),
        ),
        child: Row(
          children: [
            const Icon(Icons.business_center, color: Color(0xFF15803D)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lang.t('rep_welcome'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF166534)),
                  ),
                  Text(
                    lang.t('rep_welcome_sub'),
                    style: const TextStyle(fontSize: 11, color: Color(0xFF14532D)),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF15803D),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PharmacyDashboardScreen(
                      authService: widget.authService,
                      dbService: widget.dbService,
                    ),
                  ),
                );
              },
              child: Text(lang.t('open_dashboard'), style: const TextStyle(fontSize: 11)),
            ),
          ],
        ),
      );
    }

    if (user.isContentReviewer) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF5FF),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE9D5FF)),
        ),
        child: Row(
          children: [
            const Icon(Icons.rate_review, color: Color(0xFF7E22CE)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lang.t('reviewer_portal'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF6B21A8)),
                  ),
                  Text(
                    lang.t('reviewer_portal_sub'),
                    style: const TextStyle(fontSize: 11, color: Color(0xFF581C87)),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7E22CE),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ContentReviewScreen(
                      authService: widget.authService,
                      dbService: widget.dbService,
                    ),
                  ),
                );
              },
              child: Text(lang.t('nav_reviews'), style: const TextStyle(fontSize: 11)),
            ),
          ],
        ),
      );
    }

    // Default visitor / customer: Option to Register Pharmacy
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.add_business, color: Color(0xFF0F766E)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lang.t('are_you_owner'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  lang.t('promote_pharmacy'),
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PharmacyRegistrationScreen(
                    authService: widget.authService,
                    dbService: widget.dbService,
                    locationService: widget.locationService,
                  ),
                ),
              );
            },
            child: Text(lang.t('register_btn'), style: const TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }
}
