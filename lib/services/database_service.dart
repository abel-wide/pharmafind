import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../models/pharmacy_model.dart';
import '../models/medicine_model.dart';
import '../models/listing_model.dart';
import '../models/report_model.dart';
import '../models/activity_log_model.dart';

class DatabaseService extends ChangeNotifier {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal() {
    _initSeedData();
  }

  final List<Pharmacy> _pharmacies = [];
  final List<MedicineProduct> _medicines = [];
  final List<PharmacyListing> _listings = [];
  final List<InformationReport> _reports = [];
  final List<SavedItem> _savedItems = [];
  final List<ActivityLog> _activityLogs = [];

  // Getters
  List<Pharmacy> get pharmacies => List.unmodifiable(_pharmacies);
  List<MedicineProduct> get medicines => List.unmodifiable(_medicines);
  List<PharmacyListing> get listings => List.unmodifiable(_listings);
  List<InformationReport> get reports => List.unmodifiable(_reports);
  List<SavedItem> get savedItems => List.unmodifiable(_savedItems);
  List<ActivityLog> get activityLogs =>
      List.unmodifiable(_activityLogs..sort((a, b) => b.timestamp.compareTo(a.timestamp)));

  /// FR-06: Only approved and active pharmacy profiles shall appear in public search results.
  List<Pharmacy> getActivePharmacies({String? areaFilter}) {
    return _pharmacies.where((p) {
      if (p.status != PharmacyStatus.approved) return false;
      if (areaFilter != null &&
          areaFilter.isNotEmpty &&
          areaFilter != 'All Areas' &&
          p.area != areaFilter) {
        return false;
      }
      return true;
    }).toList();
  }

  Pharmacy? getPharmacy(String id) {
    try {
      return _pharmacies.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  MedicineProduct? getMedicine(String id) {
    try {
      return _medicines.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }

  PharmacyListing? getListing(String id) {
    try {
      return _listings.firstWhere((l) => l.id == id);
    } catch (_) {
      return null;
    }
  }

  List<PharmacyListing> getListingsForPharmacy(String pharmacyId) {
    return _listings.where((l) => l.pharmacyId == pharmacyId).toList();
  }

  /// Retrieves active public listings for a specific medicine, optionally filtered by area
  List<Map<String, dynamic>> getActiveListingsForMedicine(
    String medicineId, {
    String? areaFilter,
  }) {
    final activePharmacies = getActivePharmacies(areaFilter: areaFilter);
    final activePharmacyIds = activePharmacies.map((p) => p.id).toSet();

    final matches = _listings.where((listing) {
      return listing.medicineId == medicineId &&
          activePharmacyIds.contains(listing.pharmacyId);
    }).toList();

    return matches.map((listing) {
      final pharmacy = _pharmacies.firstWhere((p) => p.id == listing.pharmacyId);
      return {
        'listing': listing,
        'pharmacy': pharmacy,
      };
    }).toList();
  }

  /// FR-12 & FR-13: Search medicines by generic or brand name, with filters
  List<MedicineProduct> searchMedicines({
    String query = '',
    String? dosageForm,
    String? category,
  }) {
    final cleanQuery = query.trim().toLowerCase();
    return _medicines.where((med) {
      final matchesQuery = cleanQuery.isEmpty ||
          med.genericName.toLowerCase().contains(cleanQuery) ||
          med.brandName.toLowerCase().contains(cleanQuery) ||
          med.manufacturer.toLowerCase().contains(cleanQuery);

      if (!matchesQuery) return false;

      if (dosageForm != null &&
          dosageForm.isNotEmpty &&
          dosageForm != 'All Forms' &&
          med.dosageForm.toLowerCase() != dosageForm.toLowerCase()) {
        return false;
      }

      if (category != null &&
          category.isNotEmpty &&
          category != 'All Categories' &&
          med.category?.toLowerCase() != category.toLowerCase()) {
        return false;
      }

      return true;
    }).toList();
  }

  // --- Actions & Business Logic ---

  /// FR-10 & FR-11: Update reported availability with system timestamp and responsible user
  bool updateListingAvailability({
    required String listingId,
    required AvailabilityStatus newStatus,
    required User updatingUser,
    String? notes,
    double? price,
  }) {
    final index = _listings.indexWhere((l) => l.id == listingId);
    if (index == -1) return false;

    final oldListing = _listings[index];

    // FR-07: Representatives shall update only their own pharmacy information
    if (!updatingUser.isAdmin &&
        updatingUser.linkedPharmacyId != oldListing.pharmacyId) {
      return false; // Unauthorized
    }

    final updated = oldListing.copyWith(
      status: newStatus,
      lastUpdated: DateTime.now(),
      updatedByUserId: updatingUser.id,
      notes: notes ?? oldListing.notes,
      price: price ?? oldListing.price,
    );

    _listings[index] = updated;

    // FR-21: Activity logging
    final med = getMedicine(oldListing.medicineId);
    _logActivity(
      userId: updatingUser.id,
      userDisplayName: updatingUser.displayName,
      actionType: 'AVAILABILITY_UPDATE',
      description:
          'Updated availability of ${med?.genericName ?? "Medicine"} to "${newStatus.displayName}".',
    );

    notifyListeners();
    return true;
  }

  /// FR-09: Create pharmacy listing using approved catalogue products
  bool createPharmacyListing({
    required String pharmacyId,
    required String medicineId,
    required AvailabilityStatus status,
    required User creatingUser,
    String? notes,
    double? price,
  }) {
    // Check permission
    if (!creatingUser.isAdmin &&
        creatingUser.linkedPharmacyId != pharmacyId) {
      return false;
    }

    // Business rule: A pharmacy and product combination should have only one active listing
    final existingIndex = _listings.indexWhere(
      (l) => l.pharmacyId == pharmacyId && l.medicineId == medicineId,
    );

    if (existingIndex != -1) {
      // Update existing listing
      return updateListingAvailability(
        listingId: _listings[existingIndex].id,
        newStatus: status,
        updatingUser: creatingUser,
        notes: notes,
        price: price,
      );
    }

    final newListing = PharmacyListing(
      id: 'list_${DateTime.now().millisecondsSinceEpoch}',
      pharmacyId: pharmacyId,
      medicineId: medicineId,
      status: status,
      lastUpdated: DateTime.now(),
      updatedByUserId: creatingUser.id,
      notes: notes,
      price: price,
    );

    _listings.add(newListing);

    final med = getMedicine(medicineId);
    _logActivity(
      userId: creatingUser.id,
      userDisplayName: creatingUser.displayName,
      actionType: 'LISTING_CREATED',
      description:
          'Created new listing for ${med?.genericName ?? "Medicine"} as "${status.displayName}".',
    );

    notifyListeners();
    return true;
  }

  /// FR-04: Submit pharmacy registration for admin review
  Pharmacy submitPharmacyRegistration({
    required String name,
    required String licenseNumber,
    required String address,
    required String area,
    required double latitude,
    required double longitude,
    required String phone,
    required String email,
    required String openingHours,
    required List<String> services,
    required User submittingUser,
  }) {
    final newPharmacy = Pharmacy(
      id: 'pharm_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      licenseNumber: licenseNumber,
      address: address,
      area: area,
      latitude: latitude,
      longitude: longitude,
      phone: phone,
      email: email,
      openingHours: openingHours,
      services: services,
      status: PharmacyStatus.pending,
      representativeUserId: submittingUser.id,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _pharmacies.add(newPharmacy);

    _logActivity(
      userId: submittingUser.id,
      userDisplayName: submittingUser.displayName,
      actionType: 'PHARMACY_REGISTRATION',
      description: 'Submitted pharmacy registration for "$name" (License: $licenseNumber).',
    );

    notifyListeners();
    return newPharmacy;
  }

  /// FR-05: Admin review decisions (approve, reject, suspend)
  bool adminReviewPharmacy({
    required String pharmacyId,
    required PharmacyStatus newStatus,
    required String reviewNotes,
    required User adminUser,
  }) {
    if (!adminUser.isAdmin) return false;

    final index = _pharmacies.indexWhere((p) => p.id == pharmacyId);
    if (index == -1) return false;

    final old = _pharmacies[index];
    _pharmacies[index] = old.copyWith(
      status: newStatus,
      adminReviewNotes: reviewNotes,
      updatedAt: DateTime.now(),
    );

    _logActivity(
      userId: adminUser.id,
      userDisplayName: adminUser.displayName,
      actionType: 'ADMIN_PHARMACY_REVIEW',
      description:
          'Admin updated pharmacy "${old.name}" status to "${newStatus.displayName}". Notes: $reviewNotes',
    );

    notifyListeners();
    return true;
  }

  /// FR-08 & FR-20: Add new medicine to catalogue for review
  MedicineProduct submitMedicineToCatalogue({
    required String genericName,
    required String brandName,
    required String strength,
    required String dosageForm,
    required String manufacturer,
    String? manufacturingCountry,
    String? educationalDescription,
    String? educationalSource,
    String? category,
    required User submittingUser,
  }) {
    final newMed = MedicineProduct(
      id: 'med_${DateTime.now().millisecondsSinceEpoch}',
      genericName: genericName,
      brandName: brandName,
      strength: strength,
      dosageForm: dosageForm,
      manufacturer: manufacturer,
      manufacturingCountry: manufacturingCountry,
      educationalDescription: educationalDescription,
      educationalSource: educationalSource,
      educationalReviewStatus: ReviewStatus.pending,
      category: category,
      createdAt: DateTime.now(),
    );

    _medicines.add(newMed);

    _logActivity(
      userId: submittingUser.id,
      userDisplayName: submittingUser.displayName,
      actionType: 'PRODUCT_SUBMITTED',
      description: 'Submitted "$genericName ($brandName)" to catalogue for review.',
    );

    notifyListeners();
    return newMed;
  }

  /// FR-20: Educational content review approval/rejection
  bool reviewEducationalContent({
    required String medicineId,
    required ReviewStatus status,
    required User reviewerUser,
  }) {
    if (!reviewerUser.isContentReviewer && !reviewerUser.isAdmin) return false;

    final index = _medicines.indexWhere((m) => m.id == medicineId);
    if (index == -1) return false;

    final old = _medicines[index];
    _medicines[index] = old.copyWith(educationalReviewStatus: status);

    _logActivity(
      userId: reviewerUser.id,
      userDisplayName: reviewerUser.displayName,
      actionType: 'EDUCATIONAL_REVIEW',
      description:
          'Reviewer marked educational content for "${old.genericName}" as "${status.displayName}".',
    );

    notifyListeners();
    return true;
  }

  /// FR-18: Submit inaccurate information report
  InformationReport submitReport({
    required String pharmacyId,
    String? medicineId,
    required String reason,
    required String description,
    required User reportingUser,
  }) {
    final report = InformationReport(
      id: 'rep_${DateTime.now().millisecondsSinceEpoch}',
      pharmacyId: pharmacyId,
      medicineId: medicineId,
      reportedByUserId: reportingUser.id,
      reason: reason,
      description: description,
      status: ReportStatus.pending,
      createdAt: DateTime.now(),
    );

    _reports.add(report);

    final pharm = getPharmacy(pharmacyId);
    _logActivity(
      userId: reportingUser.id,
      userDisplayName: reportingUser.displayName,
      actionType: 'REPORT_SUBMITTED',
      description: 'Reported issue with pharmacy "${pharm?.name}": $reason',
    );

    notifyListeners();
    return report;
  }

  /// FR-19: Admin resolves report
  bool resolveReport({
    required String reportId,
    required ReportStatus status,
    required String resolutionNotes,
    required User adminUser,
  }) {
    if (!adminUser.isAdmin) return false;

    final index = _reports.indexWhere((r) => r.id == reportId);
    if (index == -1) return false;

    final old = _reports[index];
    _reports[index] = old.copyWith(
      status: status,
      adminResolutionNotes: resolutionNotes,
      resolvedAt: DateTime.now(),
    );

    _logActivity(
      userId: adminUser.id,
      userDisplayName: adminUser.displayName,
      actionType: 'REPORT_RESOLVED',
      description: 'Resolved report #$reportId as "${status.displayName}". Notes: $resolutionNotes',
    );

    notifyListeners();
    return true;
  }

  /// FR-17: Bookmark / Save items
  bool toggleBookmark(String userId, String itemId, String itemType) {
    final index = _savedItems.indexWhere(
      (item) => item.userId == userId && item.itemId == itemId,
    );

    if (index != -1) {
      _savedItems.removeAt(index);
      notifyListeners();
      return false; // Removed
    } else {
      _savedItems.add(SavedItem(
        id: 'save_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        itemId: itemId,
        itemType: itemType,
        savedAt: DateTime.now(),
      ));
      notifyListeners();
      return true; // Added
    }
  }

  bool isBookmarked(String userId, String itemId) {
    return _savedItems.any((item) => item.userId == userId && item.itemId == itemId);
  }

  List<SavedItem> getSavedItemsForUser(String userId) {
    return _savedItems.where((item) => item.userId == userId).toList();
  }

  void _logActivity({
    required String userId,
    required String userDisplayName,
    required String actionType,
    required String description,
  }) {
    _activityLogs.add(ActivityLog(
      id: 'act_${DateTime.now().millisecondsSinceEpoch}',
      userId: userId,
      userDisplayName: userDisplayName,
      actionType: actionType,
      description: description,
      timestamp: DateTime.now(),
    ));
  }

  // --- Seed Data Initialization ---

  void _initSeedData() {
    final now = DateTime.now();

    // 1. Medicines
    _medicines.addAll([
      MedicineProduct(
        id: 'med_1',
        genericName: 'Amoxicillin',
        brandName: 'Amoxil',
        strength: '500 mg',
        dosageForm: 'Capsule',
        manufacturer: 'GlaxoSmithKline',
        manufacturingCountry: 'United Kingdom',
        educationalDescription:
            'Amoxicillin is a penicillin antibiotic used to treat various bacterial infections including chest, throat, ear, and urinary tract infections. Always complete the prescribed duration.',
        educationalSource: 'National Formulary & WHO Essential Medicines',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Antibiotics',
        createdAt: now.subtract(const Duration(days: 90)),
      ),
      MedicineProduct(
        id: 'med_2',
        genericName: 'Paracetamol',
        brandName: 'Panadol Extra',
        strength: '500 mg',
        dosageForm: 'Tablet',
        manufacturer: 'Haleon',
        manufacturingCountry: 'France',
        educationalDescription:
            'Paracetamol is a common analgesic and antipyretic used to relieve mild-to-moderate pain and reduce fever. Adhere strictly to maximum daily dose guidelines.',
        educationalSource: 'British Pharmacopoeia',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Analgesics',
        createdAt: now.subtract(const Duration(days: 90)),
      ),
      MedicineProduct(
        id: 'med_3',
        genericName: 'Metformin Hydrochloride',
        brandName: 'Glucophage',
        strength: '850 mg',
        dosageForm: 'Tablet',
        manufacturer: 'Merck Healthcare',
        manufacturingCountry: 'Germany',
        educationalDescription:
            'Metformin is a first-line medication for the treatment of type 2 diabetes mellitus, helping control blood glucose by improving insulin sensitivity.',
        educationalSource: 'International Diabetes Federation Guidelines',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Antidiabetic',
        createdAt: now.subtract(const Duration(days: 90)),
      ),
      MedicineProduct(
        id: 'med_4',
        genericName: 'Omeprazole',
        brandName: 'Losec',
        strength: '20 mg',
        dosageForm: 'Capsule',
        manufacturer: 'AstraZeneca',
        manufacturingCountry: 'Sweden',
        educationalDescription:
            'A proton pump inhibitor (PPI) that reduces stomach acid production. Used to treat acid reflux, gastroesophageal reflux disease (GERD), and stomach ulcers.',
        educationalSource: 'Gastroenterology Clinical Guidelines',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Gastrointestinal',
        createdAt: now.subtract(const Duration(days: 90)),
      ),
      MedicineProduct(
        id: 'med_5',
        genericName: 'Azithromycin',
        brandName: 'Zithromax',
        strength: '250 mg',
        dosageForm: 'Tablet',
        manufacturer: 'Pfizer',
        manufacturingCountry: 'United States',
        educationalDescription:
            'A macrolide antibiotic used for respiratory tract, skin, and uncomplicated genital infections. Short-course therapy is commonly prescribed.',
        educationalSource: 'WHO Model Formulary',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Antibiotics',
        createdAt: now.subtract(const Duration(days: 90)),
      ),
      MedicineProduct(
        id: 'med_6',
        genericName: 'Cetirizine Hydrochloride',
        brandName: 'Zyrtec',
        strength: '10 mg',
        dosageForm: 'Tablet',
        manufacturer: 'UCB Pharma',
        manufacturingCountry: 'Switzerland',
        educationalDescription:
            'A second-generation antihistamine used to relieve allergy symptoms such as watery eyes, runny nose, itching, and hives with minimal sedation.',
        educationalSource: 'Allergy & Immunology Practice Guidance',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Antihistamine',
        createdAt: now.subtract(const Duration(days: 90)),
      ),
      MedicineProduct(
        id: 'med_7',
        genericName: 'Salbutamol',
        brandName: 'Ventolin Inhaler',
        strength: '100 mcg/dose',
        dosageForm: 'Inhaler',
        manufacturer: 'GlaxoSmithKline',
        manufacturingCountry: 'United Kingdom',
        educationalDescription:
            'A short-acting beta-2 adrenergic agonist bronchodilator for rapid relief of bronchospasm in asthma and COPD.',
        educationalSource: 'Global Initiative for Asthma (GINA)',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Respiratory',
        createdAt: now.subtract(const Duration(days: 90)),
      ),
      // Test Case Product: Country is null -> Tests Business Rule "Not confirmed"
      MedicineProduct(
        id: 'med_8',
        genericName: 'Ibuprofen',
        brandName: 'Brufen',
        strength: '400 mg',
        dosageForm: 'Tablet',
        manufacturer: 'Abbott Laboratories',
        manufacturingCountry: null, // Tests "Not confirmed"
        educationalDescription:
            'A nonsteroidal anti-inflammatory drug (NSAID) used for treating pain, fever, and inflammation.',
        educationalSource: 'Clinical Pharmacology Review',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Analgesics',
        createdAt: now.subtract(const Duration(days: 60)),
      ),
      // Test Case Product: Educational content pending review -> Tests FR-20
      MedicineProduct(
        id: 'med_9',
        genericName: 'Ciprofloxacin',
        brandName: 'Cipro XR',
        strength: '500 mg',
        dosageForm: 'Tablet',
        manufacturer: 'Bayer AG',
        manufacturingCountry: 'Germany',
        educationalDescription:
            'Broad-spectrum fluoroquinolone antibiotic used for severe urinary, bone, and joint infections.',
        educationalSource: 'Draft Pharmacology Submission',
        educationalReviewStatus: ReviewStatus.pending, // Tests unapproved banner
        category: 'Antibiotics',
        createdAt: now.subtract(const Duration(days: 10)),
      ),
      // Test Case Product: Country is null
      MedicineProduct(
        id: 'med_10',
        genericName: 'Atorvastatin Calcium',
        brandName: 'Lipitor',
        strength: '20 mg',
        dosageForm: 'Tablet',
        manufacturer: 'Viatris',
        manufacturingCountry: null, // Tests "Not confirmed"
        educationalDescription:
            'Statin lipid-lowering medication used to prevent cardiovascular disease and manage abnormal lipid levels.',
        educationalSource: 'Cardiovascular Care Standards',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Cardiovascular',
        createdAt: now.subtract(const Duration(days: 75)),
      ),
    ]);

    // 2. Pharmacies
    _pharmacies.addAll([
      Pharmacy(
        id: 'pharm_1',
        name: 'Kenema Pharmacy No. 1',
        licenseNumber: 'ET-FDA/PH-10928',
        address: 'Churchill Avenue, Arada Sub-City',
        area: 'Downtown / City Center',
        latitude: 9.0227,
        longitude: 38.7469,
        phone: '+251 11 155 2400',
        email: 'info@kenemapharmacy.et',
        openingHours: 'Open 24 Hours / 7 Days',
        services: [
          'Prescription Dispensing',
          'Blood Pressure & Glucose Check',
          'Emergency Medication Supply',
          'Wheelchair Accessible'
        ],
        status: PharmacyStatus.approved,
        representativeUserId: 'user_rep_1',
        createdAt: now.subtract(const Duration(days: 120)),
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
      Pharmacy(
        id: 'pharm_2',
        name: 'Red Cross Specialized Pharmacy',
        licenseNumber: 'ET-FDA/PH-88392',
        address: 'Ras Desta Damtew St, Near Tikur Anbessa Specialized Hospital',
        area: 'Medical District',
        latitude: 9.0350,
        longitude: 38.7580,
        phone: '+251 11 551 9022',
        email: 'dispensary@redcrosseth.org',
        openingHours: 'Mon - Sun: 7:00 AM - 11:00 PM',
        services: [
          'Compounding Medicine',
          'Specialist Hospital Consultation',
          'Chronic Illness Medication Support'
        ],
        status: PharmacyStatus.approved,
        representativeUserId: 'user_rep_2',
        createdAt: now.subtract(const Duration(days: 110)),
        updatedAt: now.subtract(const Duration(hours: 4)),
      ),
      Pharmacy(
        id: 'pharm_3',
        name: 'Lion Care Pharmacy',
        licenseNumber: 'ET-FDA/PH-44219',
        address: 'Bole Road, Next to Medhanialem Mall, Bole Sub-City',
        area: 'Uptown Suburbs',
        latitude: 9.0490,
        longitude: 38.7620,
        phone: '+251 11 663 8810',
        email: 'contact@lionpharmacy.et',
        openingHours: 'Mon - Sat: 8:00 AM - 10:00 PM (Sun: 9:00 AM - 8:00 PM)',
        services: ['Maternal & Child Health', 'Baby Care Products', 'Prescription Pickup'],
        status: PharmacyStatus.approved,
        representativeUserId: 'user_rep_3',
        createdAt: now.subtract(const Duration(days: 80)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      Pharmacy(
        id: 'pharm_4',
        name: 'Bethel Community Health & Drugstore',
        licenseNumber: 'ET-FDA/PH-66104',
        address: 'Kolfe Keranio / Bethel Main Avenue',
        area: 'West Valley',
        latitude: 9.0110,
        longitude: 38.7290,
        phone: '+251 11 349 7311',
        email: 'care@bethelhealth.et',
        openingHours: 'Mon - Sun: 8:00 AM - 9:30 PM',
        services: ['First Aid Equipment', 'Nutritional Supplements', 'OTC Products'],
        status: PharmacyStatus.approved,
        representativeUserId: 'user_rep_4',
        createdAt: now.subtract(const Duration(days: 60)),
        updatedAt: now.subtract(const Duration(days: 3)),
      ),
      Pharmacy(
        id: 'pharm_5',
        name: 'Megenagna Commercial Hub Pharmacy',
        licenseNumber: 'ET-FDA/PH-55412',
        address: 'Yeka Sub-City, Megenagna Square commercial center',
        area: 'East Side Commercial Hub',
        latitude: 9.0180,
        longitude: 38.7850,
        phone: '+251 11 646 8800',
        email: 'support@megenagnapharm.et',
        openingHours: 'Mon - Sat: 8:00 AM - 8:30 PM',
        services: ['Senior Health Consultation', 'Prescription Dispensing'],
        status: PharmacyStatus.approved,
        representativeUserId: 'user_rep_5',
        createdAt: now.subtract(const Duration(days: 45)),
        updatedAt: now.subtract(const Duration(hours: 12)),
      ),
      // Test Case Pharmacy: Pending Review -> Must NOT appear in public searches (FR-06)
      Pharmacy(
        id: 'pharm_pending',
        name: 'Green Valley Wellness Pharmacy (Pending)',
        licenseNumber: 'PH-99201-PENDING',
        address: '12 Gardenia Avenue',
        area: 'Downtown / City Center',
        latitude: 9.0260,
        longitude: 38.7420,
        phone: '+1 (555) 019-9944',
        email: 'submissions@greenvalley.com',
        openingHours: 'Pending Verification',
        services: ['General Pharmacy'],
        status: PharmacyStatus.pending,
        representativeUserId: 'user_rep_pending',
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(days: 2)),
      ),
      // Test Case Pharmacy: Suspended -> Must NOT appear in public searches (FR-06)
      Pharmacy(
        id: 'pharm_suspended',
        name: 'Metro Discount Pharmacy (Suspended)',
        licenseNumber: 'PH-44102-SUSP',
        address: '99 Old Railway Crossing',
        area: 'West Valley',
        latitude: 9.0090,
        longitude: 38.7310,
        phone: '+1 (555) 012-0000',
        email: 'metro@discount.com',
        openingHours: 'Suspended by Admin',
        services: ['None'],
        status: PharmacyStatus.suspended,
        adminReviewNotes: 'Suspended due to multiple inaccurate availability reports.',
        representativeUserId: 'user_rep_suspended',
        createdAt: now.subtract(const Duration(days: 100)),
        updatedAt: now.subtract(const Duration(days: 5)),
      ),
    ]);

    // 3. Pharmacy Listings (linking products & pharmacies with freshness & availability)
    _listings.addAll([
      // Amoxicillin (med_1)
      PharmacyListing(
        id: 'list_1',
        pharmacyId: 'pharm_1',
        medicineId: 'med_1',
        status: AvailabilityStatus.available,
        lastUpdated: now.subtract(const Duration(hours: 1, minutes: 30)), // Fresh
        updatedByUserId: 'user_rep_1',
        price: 14.50,
        notes: 'Blister pack of 20 capsules. Valid prescription required.',
      ),
      PharmacyListing(
        id: 'list_2',
        pharmacyId: 'pharm_2',
        medicineId: 'med_1',
        status: AvailabilityStatus.limited,
        lastUpdated: now.subtract(const Duration(hours: 3)), // Fresh
        updatedByUserId: 'user_rep_2',
        price: 15.00,
        notes: 'Only 3 packs left in stock. Call ahead.',
      ),
      PharmacyListing(
        id: 'list_3',
        pharmacyId: 'pharm_4',
        medicineId: 'med_1',
        status: AvailabilityStatus.available,
        lastUpdated: now.subtract(const Duration(days: 5)), // Outdated -> Tests Freshness Warning
        updatedByUserId: 'user_rep_4',
        price: 13.90,
        notes: 'Generic formulation also in stock.',
      ),

      // Paracetamol (med_2)
      PharmacyListing(
        id: 'list_4',
        pharmacyId: 'pharm_1',
        medicineId: 'med_2',
        status: AvailabilityStatus.available,
        lastUpdated: now.subtract(const Duration(hours: 6)),
        updatedByUserId: 'user_rep_1',
        price: 4.25,
        notes: 'OTC pack of 24 tablets.',
      ),
      PharmacyListing(
        id: 'list_5',
        pharmacyId: 'pharm_3',
        medicineId: 'med_2',
        status: AvailabilityStatus.available,
        lastUpdated: now.subtract(const Duration(days: 1)),
        updatedByUserId: 'user_rep_3',
        price: 4.50,
      ),
      PharmacyListing(
        id: 'list_6',
        pharmacyId: 'pharm_5',
        medicineId: 'med_2',
        status: AvailabilityStatus.unavailable,
        lastUpdated: now.subtract(const Duration(hours: 18)),
        updatedByUserId: 'user_rep_5',
        notes: 'Awaiting supplier delivery tomorrow.',
      ),

      // Metformin (med_3)
      PharmacyListing(
        id: 'list_7',
        pharmacyId: 'pharm_1',
        medicineId: 'med_3',
        status: AvailabilityStatus.available,
        lastUpdated: now.subtract(const Duration(hours: 2)),
        updatedByUserId: 'user_rep_1',
        price: 18.00,
        notes: 'Box of 100 tablets.',
      ),
      PharmacyListing(
        id: 'list_8',
        pharmacyId: 'pharm_2',
        medicineId: 'med_3',
        status: AvailabilityStatus.notRecentlyConfirmed,
        lastUpdated: now.subtract(const Duration(days: 7)), // Tests Freshness Warning
        updatedByUserId: 'user_rep_2',
        price: 18.50,
      ),

      // Omeprazole (med_4)
      PharmacyListing(
        id: 'list_9',
        pharmacyId: 'pharm_2',
        medicineId: 'med_4',
        status: AvailabilityStatus.available,
        lastUpdated: now.subtract(const Duration(hours: 5)),
        updatedByUserId: 'user_rep_2',
        price: 12.00,
      ),
      PharmacyListing(
        id: 'list_10',
        pharmacyId: 'pharm_3',
        medicineId: 'med_4',
        status: AvailabilityStatus.limited,
        lastUpdated: now.subtract(const Duration(days: 4)), // Tests Freshness Warning
        updatedByUserId: 'user_rep_3',
        price: 12.50,
      ),

      // Azithromycin (med_5)
      PharmacyListing(
        id: 'list_11',
        pharmacyId: 'pharm_1',
        medicineId: 'med_5',
        status: AvailabilityStatus.available,
        lastUpdated: now.subtract(const Duration(hours: 2)),
        updatedByUserId: 'user_rep_1',
        price: 22.00,
      ),
      PharmacyListing(
        id: 'list_12',
        pharmacyId: 'pharm_5',
        medicineId: 'med_5',
        status: AvailabilityStatus.unavailable,
        lastUpdated: now.subtract(const Duration(hours: 20)),
        updatedByUserId: 'user_rep_5',
      ),

      // Ventolin Inhaler (med_7)
      PharmacyListing(
        id: 'list_13',
        pharmacyId: 'pharm_1',
        medicineId: 'med_7',
        status: AvailabilityStatus.available,
        lastUpdated: now.subtract(const Duration(hours: 1)),
        updatedByUserId: 'user_rep_1',
        price: 9.80,
      ),
      PharmacyListing(
        id: 'list_14',
        pharmacyId: 'pharm_2',
        medicineId: 'med_7',
        status: AvailabilityStatus.available,
        lastUpdated: now.subtract(const Duration(hours: 8)),
        updatedByUserId: 'user_rep_2',
        price: 10.20,
      ),

      // Ibuprofen (med_8)
      PharmacyListing(
        id: 'list_15',
        pharmacyId: 'pharm_3',
        medicineId: 'med_8',
        status: AvailabilityStatus.available,
        lastUpdated: now.subtract(const Duration(days: 1)),
        updatedByUserId: 'user_rep_3',
        price: 6.00,
      ),

      // Listings on unapproved/suspended pharmacies to verify FR-06 test cases:
      PharmacyListing(
        id: 'list_pending',
        pharmacyId: 'pharm_pending',
        medicineId: 'med_1',
        status: AvailabilityStatus.available,
        lastUpdated: now,
        updatedByUserId: 'user_rep_pending',
      ),
    ]);

    // 4. Information Reports (Sample for Admin moderation queue)
    _reports.addAll([
      InformationReport(
        id: 'rep_1',
        pharmacyId: 'pharm_4',
        medicineId: 'med_1',
        reportedByUserId: 'user_customer_1',
        reason: 'Medicine out of stock despite "Available" listing',
        description:
            'I visited West Valley Drugstore today and staff told me Amoxicillin 500mg has been out of stock since last week.',
        status: ReportStatus.pending,
        createdAt: now.subtract(const Duration(hours: 14)),
      ),
      InformationReport(
        id: 'rep_2',
        pharmacyId: 'pharm_2',
        medicineId: null,
        reportedByUserId: 'user_customer_1',
        reason: 'Incorrect phone number',
        description: 'The listed phone line was disconnected when calling.',
        status: ReportStatus.resolved,
        adminResolutionNotes: 'Verified updated phone number with pharmacy manager.',
        createdAt: now.subtract(const Duration(days: 4)),
        resolvedAt: now.subtract(const Duration(days: 2)),
      ),
    ]);

    // 5. Initial Activity Logs
    _activityLogs.addAll([
      ActivityLog(
        id: 'act_init_1',
        userId: 'user_admin_1',
        userDisplayName: 'System Admin Alex',
        actionType: 'SYSTEM_INIT',
        description: 'PharmaFind system initialized with verified essential medicine catalogue.',
        timestamp: now.subtract(const Duration(days: 90)),
      ),
      ActivityLog(
        id: 'act_init_2',
        userId: 'user_admin_1',
        userDisplayName: 'System Admin Alex',
        actionType: 'PHARMACY_APPROVAL',
        description: 'Approved registration for City Center Community Pharmacy (PH-10928-DT).',
        timestamp: now.subtract(const Duration(days: 60)),
      ),
      ActivityLog(
        id: 'act_init_3',
        userId: 'user_rep_1',
        userDisplayName: 'Dr. Sarah Jenkins',
        actionType: 'AVAILABILITY_UPDATE',
        description: 'Updated availability of Amoxicillin 500 mg to "Available".',
        timestamp: now.subtract(const Duration(hours: 1, minutes: 30)),
      ),
    ]);
  }
}
