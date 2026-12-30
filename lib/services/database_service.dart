import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../models/pharmacy_model.dart';
import '../models/medicine_model.dart';
import '../models/listing_model.dart';
import '../models/report_model.dart';
import '../models/activity_log_model.dart';
import '../models/reservation_model.dart';
import '../models/notification_model.dart';
import '../models/review_model.dart';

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
  final List<MedicineReservation> _reservations = [];
  final List<AppNotification> _notifications = [];
  final List<PharmacyReview> _reviews = [];
  final List<String> _categories = [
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

  bool _requireEmailOtp = true;
  int _freshnessThresholdHours = 48;

  // Getters
  List<Pharmacy> get pharmacies => List.unmodifiable(_pharmacies);
  List<MedicineProduct> get medicines => List.unmodifiable(_medicines);
  List<PharmacyListing> get listings => List.unmodifiable(_listings);
  List<String> get categories => List.unmodifiable(_categories);
  bool get requireEmailOtp => _requireEmailOtp;
  int get freshnessThresholdHours => _freshnessThresholdHours;
  List<InformationReport> get reports => List.unmodifiable(_reports);
  List<SavedItem> get savedItems => List.unmodifiable(_savedItems);
  List<ActivityLog> get activityLogs =>
      List.unmodifiable(_activityLogs..sort((a, b) => b.timestamp.compareTo(a.timestamp)));
  List<MedicineReservation> get reservations =>
      List.unmodifiable(_reservations..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  List<AppNotification> get notifications =>
      List.unmodifiable(_notifications..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  List<PharmacyReview> get reviews =>
      List.unmodifiable(_reviews..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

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
    int? quantity,
    String? batchNumber,
    DateTime? expiryDate,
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
      quantity: quantity ?? oldListing.quantity,
      batchNumber: batchNumber ?? oldListing.batchNumber,
      expiryDate: expiryDate ?? oldListing.expiryDate,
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

    if (updated.isLowStock) {
      _addNotification(
        userId: 'pharmacy:${updated.pharmacyId}',
        type: NotificationType.lowStockAlert,
        title: 'Low Stock Alert',
        message:
            '${med?.genericName ?? "Medicine"} has low stock (${updated.quantity} units remaining).',
      );
    }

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
    int quantity = 20,
    String? batchNumber,
    DateTime? expiryDate,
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
        quantity: quantity,
        batchNumber: batchNumber,
        expiryDate: expiryDate,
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
      quantity: quantity,
      batchNumber: batchNumber,
      expiryDate: expiryDate,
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

  // --- Medicine Reservations & Stock Validation ---

  List<MedicineReservation> getReservationsForCustomer(String userId) {
    return reservations.where((r) => r.customerUserId == userId).toList();
  }

  List<MedicineReservation> getReservationsForPharmacy(String pharmacyId) {
    return reservations.where((r) => r.pharmacyId == pharmacyId).toList();
  }

  /// Submits a medicine reservation with stock validation to prevent overselling.
  MedicineReservation? submitReservation({
    required String listingId,
    required int quantity,
    required User customer,
    String? notes,
  }) {
    if (quantity <= 0) return null;
    final listingIdx = _listings.indexWhere((l) => l.id == listingId);
    if (listingIdx == -1) return null;

    final listing = _listings[listingIdx];
    if (listing.status == AvailabilityStatus.unavailable ||
        listing.quantity < quantity) {
      return null;
    }

    final remaining = listing.quantity - quantity;
    final nextStatus = remaining == 0
        ? AvailabilityStatus.unavailable
        : (remaining <= 5 ? AvailabilityStatus.limited : listing.status);

    _listings[listingIdx] = listing.copyWith(
      quantity: remaining,
      status: nextStatus,
      lastUpdated: DateTime.now(),
    );

    final now = DateTime.now();
    final reservation = MedicineReservation(
      id: 'res_${now.millisecondsSinceEpoch}',
      customerUserId: customer.id,
      customerName: customer.displayName,
      pharmacyId: listing.pharmacyId,
      medicineId: listing.medicineId,
      listingId: listing.id,
      quantity: quantity,
      unitPrice: listing.price,
      status: ReservationStatus.pending,
      notes: notes,
      createdAt: now,
      updatedAt: now,
    );
    _reservations.add(reservation);

    final med = getMedicine(listing.medicineId);
    final pharm = getPharmacy(listing.pharmacyId);

    _addNotification(
      userId: customer.id,
      type: NotificationType.reservationUpdate,
      title: 'Reservation Submitted',
      message:
          'Requested $quantity x ${med?.genericName ?? "Medicine"} at ${pharm?.name ?? "Pharmacy"}.',
    );
    _addNotification(
      userId: 'pharmacy:${listing.pharmacyId}',
      type: NotificationType.reservationUpdate,
      title: 'New Reservation Request',
      message:
          '${customer.displayName} requested $quantity x ${med?.genericName ?? "Medicine"}.',
    );

    _logActivity(
      userId: customer.id,
      userDisplayName: customer.displayName,
      actionType: 'RESERVATION_CREATED',
      description:
          'Reserved $quantity x ${med?.genericName ?? "Medicine"} at ${pharm?.name ?? "Pharmacy"}.',
    );

    notifyListeners();
    return reservation;
  }

  /// Updates reservation status (pharmacy rep/admin or customer cancellation).
  bool updateReservationStatus({
    required String reservationId,
    required ReservationStatus newStatus,
    required User actingUser,
    String? responseNote,
  }) {
    final idx = _reservations.indexWhere((r) => r.id == reservationId);
    if (idx == -1) return false;

    final current = _reservations[idx];
    final isCustomerCancel = newStatus == ReservationStatus.cancelled &&
        actingUser.id == current.customerUserId &&
        (current.status == ReservationStatus.pending ||
            current.status == ReservationStatus.accepted);
    final isPharmacyAuthorized = actingUser.isAdmin ||
        (actingUser.isPharmacyRep &&
            actingUser.linkedPharmacyId == current.pharmacyId);

    if (!isCustomerCancel && !isPharmacyAuthorized) return false;

    // Restore stock if rejecting or cancelling an active reservation
    final shouldRestoreStock = (newStatus == ReservationStatus.rejected ||
            newStatus == ReservationStatus.cancelled ||
            newStatus == ReservationStatus.expired) &&
        (current.status == ReservationStatus.pending ||
            current.status == ReservationStatus.accepted ||
            current.status == ReservationStatus.readyForPickup);

    if (shouldRestoreStock) {
      final listIdx = _listings.indexWhere((l) => l.id == current.listingId);
      if (listIdx != -1) {
        final listing = _listings[listIdx];
        final restoredQty = listing.quantity + current.quantity;
        _listings[listIdx] = listing.copyWith(
          quantity: restoredQty,
          status: restoredQty > 5
              ? AvailabilityStatus.available
              : AvailabilityStatus.limited,
          lastUpdated: DateTime.now(),
        );
      }
    }

    _reservations[idx] = current.copyWith(
      status: newStatus,
      pharmacyResponseNote: responseNote,
      updatedAt: DateTime.now(),
    );

    final med = getMedicine(current.medicineId);
    final pharm = getPharmacy(current.pharmacyId);

    _addNotification(
      userId: current.customerUserId,
      type: NotificationType.reservationUpdate,
      title: 'Reservation ${newStatus.displayName()}',
      message:
          '${med?.genericName ?? "Medicine"} at ${pharm?.name ?? "Pharmacy"} is now ${newStatus.displayName()}.',
    );

    _logActivity(
      userId: actingUser.id,
      userDisplayName: actingUser.displayName,
      actionType: 'RESERVATION_UPDATED',
      description:
          'Updated reservation #$reservationId to ${newStatus.displayName()}.',
    );

    notifyListeners();
    return true;
  }

  // --- Inventory Alerts (Low Stock & Expiring Soon) ---

  List<PharmacyListing> getLowStockListings(String pharmacyId) {
    return _listings
        .where((l) => l.pharmacyId == pharmacyId && l.isLowStock)
        .toList();
  }

  List<PharmacyListing> getExpiringListings(String pharmacyId) {
    return _listings
        .where((l) => l.pharmacyId == pharmacyId && l.isExpiringSoon)
        .toList();
  }

  // --- In-App Notifications ---

  List<AppNotification> getNotificationsForUser(User user) {
    return notifications.where((n) {
      if (n.userId == user.id || n.userId == 'all') return true;
      if (user.isPharmacyRep &&
          user.linkedPharmacyId != null &&
          n.userId == 'pharmacy:${user.linkedPharmacyId}') {
        return true;
      }
      if (user.isAdmin) return true;
      return false;
    }).toList();
  }

  int getUnreadNotificationCount(User user) {
    return getNotificationsForUser(user).where((n) => !n.isRead).length;
  }

  void markNotificationRead(String notificationId) {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx != -1 && !_notifications[idx].isRead) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      notifyListeners();
    }
  }

  void markAllNotificationsRead(User user) {
    final userIds = getNotificationsForUser(user).map((n) => n.id).toSet();
    bool changed = false;
    for (int i = 0; i < _notifications.length; i++) {
      if (userIds.contains(_notifications[i].id) && !_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void _addNotification({
    required String userId,
    required NotificationType type,
    required String title,
    required String message,
  }) {
    _notifications.add(
      AppNotification(
        id: 'notif_${DateTime.now().microsecondsSinceEpoch}',
        userId: userId,
        type: type,
        title: title,
        message: message,
        createdAt: DateTime.now(),
      ),
    );
  }

  // --- Pharmacy Reviews & Ratings ---

  List<PharmacyReview> getReviewsForPharmacy(String pharmacyId) {
    return reviews.where((r) => r.pharmacyId == pharmacyId).toList();
  }

  double getAverageRatingForPharmacy(String pharmacyId) {
    final list = getReviewsForPharmacy(pharmacyId);
    if (list.isEmpty) return 0.0;
    final sum = list.fold<int>(0, (acc, r) => acc + r.rating);
    return sum / list.length;
  }

  PharmacyReview submitPharmacyReview({
    required String pharmacyId,
    required User user,
    required int rating,
    required String comment,
  }) {
    final review = PharmacyReview(
      id: 'rev_${DateTime.now().millisecondsSinceEpoch}',
      pharmacyId: pharmacyId,
      userId: user.id,
      userName: user.displayName,
      rating: rating.clamp(1, 5),
      comment: comment.trim(),
      createdAt: DateTime.now(),
    );
    _reviews.add(review);
    notifyListeners();
    return review;
  }

  // --- Super Admin Platform Management ---

  void updateSystemSettings({
    required User actingUser,
    bool? requireEmailOtp,
    int? freshnessThresholdHours,
  }) {
    if (!actingUser.isSuperAdmin) return;
    if (requireEmailOtp != null) _requireEmailOtp = requireEmailOtp;
    if (freshnessThresholdHours != null) {
      _freshnessThresholdHours = freshnessThresholdHours;
    }
    _logActivity(
      userId: actingUser.id,
      userDisplayName: actingUser.displayName,
      actionType: 'SETTINGS_UPDATED',
      description:
          'Updated system settings (OTP: $_requireEmailOtp, Freshness: ${_freshnessThresholdHours}h).',
    );
    notifyListeners();
  }

  bool addCategory({required String name, required User actingUser}) {
    if (!actingUser.isAdmin) return false;
    final trimmed = name.trim();
    if (trimmed.isEmpty || _categories.contains(trimmed)) return false;
    _categories.add(trimmed);
    _logActivity(
      userId: actingUser.id,
      userDisplayName: actingUser.displayName,
      actionType: 'CATEGORY_ADDED',
      description: 'Added medicine category "$trimmed".',
    );
    notifyListeners();
    return true;
  }

  bool removeCategory({required String name, required User actingUser}) {
    if (!actingUser.isSuperAdmin) return false;
    final removed = _categories.remove(name);
    if (removed) {
      _logActivity(
        userId: actingUser.id,
        userDisplayName: actingUser.displayName,
        actionType: 'CATEGORY_REMOVED',
        description: 'Removed medicine category "$name".',
      );
      notifyListeners();
    }
    return removed;
  }

  MedicineProduct? addCatalogMedicine({
    required User actingUser,
    required String genericName,
    required String brandName,
    required String strength,
    required String dosageForm,
    required String manufacturer,
    required String category,
    String? countryOfOrigin,
    String? description,
  }) {
    if (!actingUser.isAdmin) return null;
    final product = MedicineProduct(
      id: 'med_${DateTime.now().millisecondsSinceEpoch}',
      genericName: genericName.trim(),
      brandName: brandName.trim(),
      strength: strength.trim(),
      dosageForm: dosageForm.trim(),
      manufacturer: manufacturer.trim(),
      manufacturingCountry: countryOfOrigin?.trim().isEmpty ?? true
          ? null
          : countryOfOrigin!.trim(),
      educationalDescription: description?.trim().isEmpty ?? true
          ? 'Approved catalog entry managed by platform administration.'
          : description!.trim(),
      educationalSource: 'Central Medicine Catalog',
      educationalReviewStatus: ReviewStatus.approved,
      category: category,
      createdAt: DateTime.now(),
    );
    _medicines.add(product);
    _logActivity(
      userId: actingUser.id,
      userDisplayName: actingUser.displayName,
      actionType: 'CATALOG_MEDICINE_ADDED',
      description: 'Added ${product.genericName} (${product.strength}) to central catalog.',
    );
    notifyListeners();
    return product;
  }

  Map<String, dynamic> getPriceMonitoringSummary() {
    final priced = _listings.where((l) => l.price != null).toList();
    if (priced.isEmpty) {
      return {'minPrice': 0.0, 'maxPrice': 0.0, 'avgPrice': 0.0, 'pricedCount': 0};
    }
    double minP = priced.first.price!;
    double maxP = priced.first.price!;
    double sum = 0;
    for (final l in priced) {
      final p = l.price!;
      if (p < minP) minP = p;
      if (p > maxP) maxP = p;
      sum += p;
    }
    return {
      'minPrice': minP,
      'maxPrice': maxP,
      'avgPrice': sum / priced.length,
      'pricedCount': priced.length,
    };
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
      MedicineProduct(
        id: 'med_11',
        genericName: 'Diclofenac Sodium',
        brandName: 'Voltaren',
        strength: '50 mg',
        dosageForm: 'Tablet',
        manufacturer: 'Novartis',
        manufacturingCountry: 'Switzerland',
        educationalDescription:
            'Non-steroidal anti-inflammatory painkiller used to relieve joint, muscle, and post-operative pain.',
        educationalSource: 'WHO Essential Medicines List',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Painkillers',
        createdAt: now.subtract(const Duration(days: 30)),
      ),
      MedicineProduct(
        id: 'med_12',
        genericName: 'Ascorbic Acid + Zinc',
        brandName: 'Vitamin C Complex',
        strength: '500 mg / 10 mg',
        dosageForm: 'Tablet',
        manufacturer: 'Julphar',
        manufacturingCountry: 'UAE',
        educationalDescription:
            'Essential vitamin and mineral supplement supporting immune function and tissue repair.',
        educationalSource: 'National Nutritional Guidelines',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Vitamins & Supplements',
        createdAt: now.subtract(const Duration(days: 28)),
      ),
      MedicineProduct(
        id: 'med_13',
        genericName: 'Amlodipine Besylate',
        brandName: 'Norvasc',
        strength: '5 mg',
        dosageForm: 'Tablet',
        manufacturer: 'Pfizer',
        manufacturingCountry: 'Germany',
        educationalDescription:
            'Calcium channel blocker antihypertensive medication used to manage high blood pressure.',
        educationalSource: 'Cardiovascular Care Standards',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Antihypertensive Drugs',
        createdAt: now.subtract(const Duration(days: 25)),
      ),
      MedicineProduct(
        id: 'med_14',
        genericName: 'Hydrocortisone Cream',
        brandName: 'Cortaid',
        strength: '1%',
        dosageForm: 'Cream',
        manufacturer: 'EPHARM',
        manufacturingCountry: 'Ethiopia',
        educationalDescription:
            'Topical corticosteroid used to reduce skin redness, itching, and mild inflammatory rashes.',
        educationalSource: 'Dermatology Care Reference',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Skin Care Medicines',
        createdAt: now.subtract(const Duration(days: 20)),
      ),
      MedicineProduct(
        id: 'med_15',
        genericName: 'Ciprofloxacin Ophthalmic',
        brandName: 'Ciloxan Drops',
        strength: '0.3%',
        dosageForm: 'Drops',
        manufacturer: 'Alcon',
        manufacturingCountry: 'Belgium',
        educationalDescription:
            'Sterile antibiotic eye and ear drops used for bacterial conjunctivitis and outer ear infections.',
        educationalSource: 'Ophthalmic Formulary Guide',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Eye & Ear Drops',
        createdAt: now.subtract(const Duration(days: 15)),
      ),
      MedicineProduct(
        id: 'med_16',
        genericName: 'Povidone-Iodine Solution',
        brandName: 'Betadine Antiseptic',
        strength: '10%',
        dosageForm: 'Solution',
        manufacturer: 'Mundipharma',
        manufacturingCountry: 'Germany',
        educationalDescription:
            'Broad-spectrum topical antiseptic used for minor wound cleansing and first aid care.',
        educationalSource: 'First Aid Essentials Guide',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'First Aid Medicines',
        createdAt: now.subtract(const Duration(days: 12)),
      ),
      MedicineProduct(
        id: 'med_17',
        genericName: 'Oral Rehydration Salts (ORS)',
        brandName: 'Lemlem ORS',
        strength: '20.5 g Sachet',
        dosageForm: 'Powder',
        manufacturer: 'EPHARM',
        manufacturingCountry: 'Ethiopia',
        educationalDescription:
            'Balanced electrolyte powder used to prevent and treat dehydration caused by diarrhea.',
        educationalSource: 'WHO Essential Medicines List',
        educationalReviewStatus: ReviewStatus.approved,
        category: 'Other Medicines',
        createdAt: now.subtract(const Duration(days: 10)),
      ),
    ]);

    // 2. Pharmacies (55 approved pharmacies across all 11 Addis Ababa sub-cities + 2 test cases)
    Pharmacy makePharmacy({
      required String id,
      required String name,
      required String license,
      required String address,
      required String area,
      required double lat,
      required double lon,
      required String phone,
      required String email,
      required String hours,
      required List<String> services,
      required String repId,
      int daysAgo = 90,
      int hoursAgo = 4,
    }) {
      return Pharmacy(
        id: id,
        name: name,
        licenseNumber: license,
        address: address,
        area: area,
        latitude: lat,
        longitude: lon,
        phone: phone,
        email: email,
        openingHours: hours,
        services: services,
        status: PharmacyStatus.approved,
        representativeUserId: repId,
        createdAt: now.subtract(Duration(days: daysAgo)),
        updatedAt: now.subtract(Duration(hours: hoursAgo)),
      );
    }

    _pharmacies.addAll([
      // 1. Addis Ketema (አዲስ ከተማ)
      makePharmacy(
        id: 'pharm_1',
        name: 'Kenema Pharmacy No. 1',
        license: 'ET-FDA/AK-1001',
        address: 'Merkato Commercial Center, Addis Ketema Sub-City',
        area: 'Addis Ketema',
        lat: 9.0335,
        lon: 38.7362,
        phone: '+251 11 155 2400',
        email: 'kenema1@pharmafind.et',
        hours: 'Open 24 Hours / 7 Days',
        services: ['Prescription Dispensing', 'Emergency Medication Supply', 'Blood Pressure & Glucose Check'],
        repId: 'user_rep_1',
        daysAgo: 120,
        hoursAgo: 2,
      ),
      makePharmacy(
        id: 'pharm_2',
        name: 'Harar Pharmacy',
        license: 'ET-FDA/AK-1002',
        address: 'Merkato Harar Tera, Addis Ketema Sub-City',
        area: 'Addis Ketema',
        lat: 9.0342,
        lon: 38.7325,
        phone: '+251 11 275 4110',
        email: 'harar@pharmafind.et',
        hours: 'Mon - Sun: 7:30 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'OTC Products', 'Chronic Illness Support'],
        repId: 'user_rep_2',
        daysAgo: 110,
        hoursAgo: 4,
      ),
      makePharmacy(
        id: 'pharm_3',
        name: 'Zacshalom Pharmacy',
        license: 'ET-FDA/AK-1003',
        address: 'Abnet – Merkato Road, Addis Ketema Sub-City',
        area: 'Addis Ketema',
        lat: 9.0318,
        lon: 38.7264,
        phone: '+251 11 276 8820',
        email: 'zacshalom@pharmafind.et',
        hours: 'Mon - Sat: 8:00 AM - 9:30 PM',
        services: ['Maternal & Child Health', 'Prescription Pickup'],
        repId: 'user_rep_3',
      ),
      makePharmacy(
        id: 'pharm_4',
        name: 'St. Lalibela Pharmacy',
        license: 'ET-FDA/AK-1004',
        address: 'Gojjam Berenda, Addis Ketema Sub-City',
        area: 'Addis Ketema',
        lat: 9.0385,
        lon: 38.7295,
        phone: '+251 11 277 1904',
        email: 'lalibela@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 9:00 PM',
        services: ['First Aid Equipment', 'Nutritional Supplements', 'OTC Products'],
        repId: 'user_rep_4',
      ),
      makePharmacy(
        id: 'pharm_5',
        name: 'Helix Pharmacy',
        license: 'ET-FDA/AK-1005',
        address: 'Sebategna Square, Addis Ketema Sub-City',
        area: 'Addis Ketema',
        lat: 9.0365,
        lon: 38.7235,
        phone: '+251 11 278 3350',
        email: 'helix@pharmafind.et',
        hours: 'Mon - Sat: 8:00 AM - 8:30 PM',
        services: ['Prescription Dispensing', 'Blood Pressure Check'],
        repId: 'user_rep_5',
      ),

      // 2. Akaki Kality (አቃቂ ቃሊቲ)
      makePharmacy(
        id: 'pharm_6',
        name: 'Kenema Pharmacy – Akaki',
        license: 'ET-FDA/AQ-2001',
        address: 'Akaki Beseka Main St, Akaki Kality Sub-City',
        area: 'Akaki Kality',
        lat: 8.8765,
        lon: 38.7860,
        phone: '+251 11 434 1120',
        email: 'kenema.akaki@pharmafind.et',
        hours: 'Open 24 Hours / 7 Days',
        services: ['Prescription Dispensing', 'Emergency Medication Supply'],
        repId: 'user_rep_6',
      ),
      makePharmacy(
        id: 'pharm_7',
        name: 'Emanuel Pharmacy',
        license: 'ET-FDA/AQ-2002',
        address: 'Kality Gebriel Roundabout, Akaki Kality Sub-City',
        area: 'Akaki Kality',
        lat: 8.9320,
        lon: 38.7650,
        phone: '+251 11 439 4521',
        email: 'emanuel@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'Baby Care Products'],
        repId: 'user_rep_7',
      ),
      makePharmacy(
        id: 'pharm_8',
        name: 'Abet Pharmacy',
        license: 'ET-FDA/AQ-2003',
        address: 'Saris – Kality Corridor, Akaki Kality Sub-City',
        area: 'Akaki Kality',
        lat: 8.9480,
        lon: 38.7625,
        phone: '+251 11 440 7780',
        email: 'abet@pharmafind.et',
        hours: 'Mon - Sat: 8:00 AM - 9:30 PM',
        services: ['First Aid Equipment', 'Chronic Illness Support'],
        repId: 'user_rep_8',
      ),
      makePharmacy(
        id: 'pharm_9',
        name: 'Abol Pharmacy',
        license: 'ET-FDA/AQ-2004',
        address: 'Tuludimtu Square, Akaki Kality Sub-City',
        area: 'Akaki Kality',
        lat: 8.8940,
        lon: 38.8020,
        phone: '+251 11 435 9088',
        email: 'abol@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 9:00 PM',
        services: ['OTC Products', 'Prescription Dispensing'],
        repId: 'user_rep_9',
      ),
      makePharmacy(
        id: 'pharm_10',
        name: 'Kenema Pharmacy – Kality Total',
        license: 'ET-FDA/AQ-2005',
        address: 'Kality Total / Maseltegna, Akaki Kality Sub-City',
        area: 'Akaki Kality',
        lat: 8.9265,
        lon: 38.7695,
        phone: '+251 11 439 6100',
        email: 'kenema.kality@pharmafind.et',
        hours: 'Mon - Sun: 7:00 AM - 11:00 PM',
        services: ['Prescription Dispensing', 'Blood Pressure & Glucose Check'],
        repId: 'user_rep_10',
      ),

      // 3. Arada (አራዳ)
      makePharmacy(
        id: 'pharm_11',
        name: 'Lion Pharmacy',
        license: 'ET-FDA/AR-3001',
        address: 'Piassa, Churchill Avenue, Arada Sub-City',
        area: 'Arada',
        lat: 9.0332,
        lon: 38.7515,
        phone: '+251 11 156 2210',
        email: 'lion.arada@pharmafind.et',
        hours: 'Mon - Sun: 7:30 AM - 10:30 PM',
        services: ['Prescription Dispensing', 'Compounding Medicine'],
        repId: 'user_rep_11',
      ),
      makePharmacy(
        id: 'pharm_12',
        name: 'Anbessa Pharmacy',
        license: 'ET-FDA/AR-3002',
        address: 'De Gaulle Square, Piassa, Arada Sub-City',
        area: 'Arada',
        lat: 9.0348,
        lon: 38.7528,
        phone: '+251 11 155 4890',
        email: 'anbessa@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'Wheelchair Accessible'],
        repId: 'user_rep_12',
      ),
      makePharmacy(
        id: 'pharm_13',
        name: 'Arada Pharmacy',
        license: 'ET-FDA/AR-3003',
        address: 'Arada Giorgis Square, Arada Sub-City',
        area: 'Arada',
        lat: 9.0368,
        lon: 38.7510,
        phone: '+251 11 157 0912',
        email: 'arada@pharmafind.et',
        hours: 'Mon - Sat: 8:00 AM - 9:30 PM',
        services: ['OTC Products', 'Senior Health Consultation'],
        repId: 'user_rep_13',
      ),
      makePharmacy(
        id: 'pharm_14',
        name: 'SOLO-DA Pharmacy',
        license: 'ET-FDA/AR-3004',
        address: '4 Kilo, King George VI St, Arada Sub-City',
        area: 'Arada',
        lat: 9.0338,
        lon: 38.7620,
        phone: '+251 11 124 7731',
        email: 'soloda@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'First Aid Equipment'],
        repId: 'user_rep_14',
      ),
      makePharmacy(
        id: 'pharm_15',
        name: 'Semen Pharmacy',
        license: 'ET-FDA/AR-3005',
        address: 'Semen Mazegaja Area, Arada Sub-City',
        area: 'Arada',
        lat: 9.0445,
        lon: 38.7490,
        phone: '+251 11 156 8420',
        email: 'semen@pharmafind.et',
        hours: 'Mon - Sat: 8:00 AM - 9:00 PM',
        services: ['Prescription Dispensing', 'Maternal & Child Health'],
        repId: 'user_rep_15',
      ),

      // 4. Bole (ቦሌ)
      makePharmacy(
        id: 'pharm_16',
        name: 'The Super Pharmacy',
        license: 'ET-FDA/BL-4001',
        address: 'Bole Medhanialem Area, Bole Sub-City',
        area: 'Bole',
        lat: 8.9975,
        lon: 38.7885,
        phone: '+251 11 662 5500',
        email: 'super@pharmafind.et',
        hours: 'Open 24 Hours / 7 Days',
        services: ['Prescription Dispensing', 'Cold-Chain Storage', 'Wheelchair Accessible'],
        repId: 'user_rep_16',
      ),
      makePharmacy(
        id: 'pharm_17',
        name: 'Bole Pharmacy',
        license: 'ET-FDA/BL-4002',
        address: 'Bole Main Road (Brass), Bole Sub-City',
        area: 'Bole',
        lat: 8.9912,
        lon: 38.7810,
        phone: '+251 11 661 3209',
        email: 'bole@pharmafind.et',
        hours: 'Mon - Sun: 7:30 AM - 11:00 PM',
        services: ['Prescription Dispensing', 'Maternal & Child Health'],
        repId: 'user_rep_17',
      ),
      makePharmacy(
        id: 'pharm_18',
        name: 'Moringa Pharmacy No. 1',
        license: 'ET-FDA/BL-4003',
        address: 'Bole Atlas Junction, Bole Sub-City',
        area: 'Bole',
        lat: 9.0040,
        lon: 38.7795,
        phone: '+251 11 663 1840',
        email: 'moringa1@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 10:00 PM',
        services: ['Nutritional Supplements', 'Blood Pressure & Glucose Check'],
        repId: 'user_rep_18',
      ),
      makePharmacy(
        id: 'pharm_19',
        name: 'Ruth Pharmacy',
        license: 'ET-FDA/BL-4004',
        address: 'Bole Rwanda / Edna Mall Area, Bole Sub-City',
        area: 'Bole',
        lat: 8.9935,
        lon: 38.7855,
        phone: '+251 11 662 7914',
        email: 'ruth@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 9:30 PM',
        services: ['Baby Care Products', 'OTC Products'],
        repId: 'user_rep_19',
      ),
      makePharmacy(
        id: 'pharm_20',
        name: 'Mafiz Pharmacy',
        license: 'ET-FDA/BL-4005',
        address: 'Bole Bulbula / Gerji Corridor, Bole Sub-City',
        area: 'Bole',
        lat: 8.9825,
        lon: 38.7980,
        phone: '+251 11 667 4412',
        email: 'mafiz@pharmafind.et',
        hours: 'Mon - Sat: 8:00 AM - 9:30 PM',
        services: ['Prescription Dispensing', 'First Aid Equipment'],
        repId: 'user_rep_20',
      ),

      // 5. Gullele (ጉለሌ)
      makePharmacy(
        id: 'pharm_21',
        name: 'Abyssinia Pharmacy 2',
        license: 'ET-FDA/GL-5001',
        address: 'Shiromeda Road, Gullele Sub-City',
        area: 'Gullele',
        lat: 9.0595,
        lon: 38.7590,
        phone: '+251 11 123 6610',
        email: 'abyssinia2@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'Chronic Illness Support'],
        repId: 'user_rep_21',
      ),
      makePharmacy(
        id: 'pharm_22',
        name: 'Alpha Pharmacy',
        license: 'ET-FDA/GL-5002',
        address: 'Addisu Gebeya Square, Gullele Sub-City',
        area: 'Gullele',
        lat: 9.0540,
        lon: 38.7385,
        phone: '+251 11 126 9901',
        email: 'alpha@pharmafind.et',
        hours: 'Mon - Sun: 7:30 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'Blood Pressure Check'],
        repId: 'user_rep_22',
      ),
      makePharmacy(
        id: 'pharm_23',
        name: 'Selale Pharmacy',
        license: 'ET-FDA/GL-5003',
        address: 'Wingate / Shegole Area, Gullele Sub-City',
        area: 'Gullele',
        lat: 9.0615,
        lon: 38.7245,
        phone: '+251 11 279 4418',
        email: 'selale@pharmafind.et',
        hours: 'Mon - Sat: 8:00 AM - 9:00 PM',
        services: ['OTC Products', 'First Aid Equipment'],
        repId: 'user_rep_23',
      ),
      makePharmacy(
        id: 'pharm_24',
        name: 'Ethio-German Pharmacy',
        license: 'ET-FDA/GL-5004',
        address: 'Pasteur / St. Paul Hospital Area, Gullele Sub-City',
        area: 'Gullele',
        lat: 9.0475,
        lon: 38.7295,
        phone: '+251 11 275 8832',
        email: 'ethiogerman@pharmafind.et',
        hours: 'Open 24 Hours / 7 Days',
        services: ['Specialist Hospital Consultation', 'Compounding Medicine'],
        repId: 'user_rep_24',
      ),
      makePharmacy(
        id: 'pharm_25',
        name: 'Weyn Pharmacy',
        license: 'ET-FDA/GL-5005',
        address: '6 Kilo – Entoto Road, Gullele Sub-City',
        area: 'Gullele',
        lat: 9.0485,
        lon: 38.7580,
        phone: '+251 11 122 5109',
        email: 'weyn@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 9:30 PM',
        services: ['Prescription Dispensing', 'Nutritional Supplements'],
        repId: 'user_rep_25',
      ),

      // 6. Kirkos (ቂርቆስ)
      makePharmacy(
        id: 'pharm_26',
        name: 'Semayawi Pharmacy',
        license: 'ET-FDA/KR-6001',
        address: 'Kazanchis Business District, Kirkos Sub-City',
        area: 'Kirkos',
        lat: 9.0175,
        lon: 38.7685,
        phone: '+251 11 552 3311',
        email: 'semayawi@pharmafind.et',
        hours: 'Mon - Sun: 7:30 AM - 10:30 PM',
        services: ['Prescription Dispensing', 'Wheelchair Accessible'],
        repId: 'user_rep_26',
      ),
      makePharmacy(
        id: 'pharm_27',
        name: 'Biherawi Pharmacy',
        license: 'ET-FDA/KR-6002',
        address: 'National Theatre (Biherawi), Kirkos Sub-City',
        area: 'Kirkos',
        lat: 9.0170,
        lon: 38.7520,
        phone: '+251 11 551 7420',
        email: 'biherawi@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'Senior Health Consultation'],
        repId: 'user_rep_27',
      ),
      makePharmacy(
        id: 'pharm_28',
        name: 'Loli Pharmacy',
        license: 'ET-FDA/KR-6003',
        address: 'Meskel Flower Avenue, Kirkos Sub-City',
        area: 'Kirkos',
        lat: 8.9985,
        lon: 38.7635,
        phone: '+251 11 466 8025',
        email: 'loli@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 10:00 PM',
        services: ['Maternal & Child Health', 'Baby Care Products'],
        repId: 'user_rep_28',
      ),
      makePharmacy(
        id: 'pharm_29',
        name: 'Addis Fews Pharmacy',
        license: 'ET-FDA/KR-6004',
        address: 'Wollo Sefer, Ethio-China St, Kirkos Sub-City',
        area: 'Kirkos',
        lat: 9.0015,
        lon: 38.7705,
        phone: '+251 11 467 1950',
        email: 'addisfews@pharmafind.et',
        hours: 'Mon - Sat: 8:00 AM - 9:30 PM',
        services: ['Prescription Dispensing', 'Blood Pressure & Glucose Check'],
        repId: 'user_rep_29',
      ),
      makePharmacy(
        id: 'pharm_30',
        name: 'Adams Pharmacy',
        license: 'ET-FDA/KR-6005',
        address: 'Olympia – Bambis Road, Kirkos Sub-City',
        area: 'Kirkos',
        lat: 9.0045,
        lon: 38.7660,
        phone: '+251 11 553 6044',
        email: 'adams@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'OTC Products'],
        repId: 'user_rep_30',
      ),

      // 7. Kolfe Keranio (ኮልፌ ቀራንዮ)
      makePharmacy(
        id: 'pharm_31',
        name: 'Moaa Pharmacy',
        license: 'ET-FDA/KK-7001',
        address: 'Tor Hailoch Junction, Kolfe Keranio Sub-City',
        area: 'Kolfe Keranio',
        lat: 9.0125,
        lon: 38.7210,
        phone: '+251 11 371 8810',
        email: 'moaa@pharmafind.et',
        hours: 'Mon - Sun: 7:30 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'Emergency Medication Supply'],
        repId: 'user_rep_31',
      ),
      makePharmacy(
        id: 'pharm_32',
        name: 'Ehtmamachoch Pharmacy',
        license: 'ET-FDA/KK-7002',
        address: 'Bethel Main Avenue, Kolfe Keranio Sub-City',
        area: 'Kolfe Keranio',
        lat: 9.0065,
        lon: 38.6985,
        phone: '+251 11 349 5201',
        email: 'ehtmamachoch@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 9:30 PM',
        services: ['Maternal & Child Health', 'OTC Products'],
        repId: 'user_rep_32',
      ),
      makePharmacy(
        id: 'pharm_33',
        name: 'Wubalem Pharmacy',
        license: 'ET-FDA/KK-7003',
        address: 'Ayer Tena Square, Kolfe Keranio Sub-City',
        area: 'Kolfe Keranio',
        lat: 8.9850,
        lon: 38.6990,
        phone: '+251 11 348 1190',
        email: 'wubalem@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 9:30 PM',
        services: ['Prescription Dispensing', 'First Aid Equipment'],
        repId: 'user_rep_33',
      ),
      makePharmacy(
        id: 'pharm_34',
        name: 'Rise Pharmacy',
        license: 'ET-FDA/KK-7004',
        address: 'Alem Bank – Keranio Road, Kolfe Keranio Sub-City',
        area: 'Kolfe Keranio',
        lat: 9.0035,
        lon: 38.7060,
        phone: '+251 11 347 6420',
        email: 'rise@pharmafind.et',
        hours: 'Mon - Sat: 8:00 AM - 9:00 PM',
        services: ['Nutritional Supplements', 'Blood Pressure Check'],
        repId: 'user_rep_34',
      ),
      makePharmacy(
        id: 'pharm_35',
        name: 'Abo Pharmacy',
        license: 'ET-FDA/KK-7005',
        address: 'Zenebe Werk / Alert Hospital Area, Kolfe Keranio Sub-City',
        area: 'Kolfe Keranio',
        lat: 8.9920,
        lon: 38.7115,
        phone: '+251 11 372 3095',
        email: 'abo@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'Chronic Illness Support'],
        repId: 'user_rep_35',
      ),

      // 8. Lemi Kura (ለሚ ኩራ)
      makePharmacy(
        id: 'pharm_36',
        name: 'Benti Pharmacy',
        license: 'ET-FDA/LK-8001',
        address: 'CMC Michael Square, Lemi Kura Sub-City',
        area: 'Lemi Kura',
        lat: 9.0205,
        lon: 38.8380,
        phone: '+251 11 647 8801',
        email: 'benti@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'Baby Care Products'],
        repId: 'user_rep_36',
      ),
      makePharmacy(
        id: 'pharm_37',
        name: 'Mam Drug Store',
        license: 'ET-FDA/LK-8002',
        address: 'Salite Mihret Junction, Lemi Kura Sub-City',
        area: 'Lemi Kura',
        lat: 9.0190,
        lon: 38.8260,
        phone: '+251 11 646 2910',
        email: 'mam@pharmafind.et',
        hours: 'Mon - Sat: 8:00 AM - 9:30 PM',
        services: ['OTC Products', 'First Aid Equipment'],
        repId: 'user_rep_37',
      ),
      makePharmacy(
        id: 'pharm_38',
        name: 'Kenema Pharmacy – Summit',
        license: 'ET-FDA/LK-8003',
        address: 'Summit Condominium Center, Lemi Kura Sub-City',
        area: 'Lemi Kura',
        lat: 9.0045,
        lon: 38.8540,
        phone: '+251 11 668 4100',
        email: 'kenema.summit@pharmafind.et',
        hours: 'Mon - Sun: 7:30 AM - 10:30 PM',
        services: ['Prescription Dispensing', 'Emergency Medication Supply'],
        repId: 'user_rep_38',
      ),
      makePharmacy(
        id: 'pharm_39',
        name: 'Kenema Pharmacy – Ayat',
        license: 'ET-FDA/LK-8004',
        address: 'Ayat Roundabout, Lemi Kura Sub-City',
        area: 'Lemi Kura',
        lat: 9.0225,
        lon: 38.8760,
        phone: '+251 11 669 5230',
        email: 'kenema.ayat@pharmafind.et',
        hours: 'Open 24 Hours / 7 Days',
        services: ['Prescription Dispensing', 'Blood Pressure & Glucose Check'],
        repId: 'user_rep_39',
      ),
      makePharmacy(
        id: 'pharm_40',
        name: 'Kenema Pharmacy – Bole Arabsa',
        license: 'ET-FDA/LK-8005',
        address: 'Bole Arabsa Condominium, Lemi Kura Sub-City',
        area: 'Lemi Kura',
        lat: 8.9890,
        lon: 38.8820,
        phone: '+251 11 668 9012',
        email: 'kenema.arabsa@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'Maternal & Child Health'],
        repId: 'user_rep_40',
      ),

      // 9. Lideta (ልደታ)
      makePharmacy(
        id: 'pharm_41',
        name: 'Abyssinia Pharmacy 3',
        license: 'ET-FDA/LD-9001',
        address: 'Balcha Hospital Road, Lideta Sub-City',
        area: 'Lideta',
        lat: 9.0125,
        lon: 38.7395,
        phone: '+251 11 551 3080',
        email: 'abyssinia3@pharmafind.et',
        hours: 'Mon - Sun: 7:30 AM - 10:30 PM',
        services: ['Specialist Hospital Consultation', 'Prescription Dispensing'],
        repId: 'user_rep_41',
      ),
      makePharmacy(
        id: 'pharm_42',
        name: 'Lideta Church Pharmacy',
        license: 'ET-FDA/LD-9002',
        address: 'Near Lideta Mariam Church, Lideta Sub-City',
        area: 'Lideta',
        lat: 9.0138,
        lon: 38.7365,
        phone: '+251 11 552 4419',
        email: 'lidetachurch@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 9:30 PM',
        services: ['Prescription Dispensing', 'OTC Products'],
        repId: 'user_rep_42',
      ),
      makePharmacy(
        id: 'pharm_43',
        name: 'Lideta Condominium Pharmacy',
        license: 'ET-FDA/LD-9003',
        address: 'Lideta Condominiums Block 4, Lideta Sub-City',
        area: 'Lideta',
        lat: 9.0105,
        lon: 38.7345,
        phone: '+251 11 554 7120',
        email: 'lidetacondo@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 9:30 PM',
        services: ['First Aid Equipment', 'Baby Care Products'],
        repId: 'user_rep_43',
      ),
      makePharmacy(
        id: 'pharm_44',
        name: 'Mexico Lideta Pharmacy',
        license: 'ET-FDA/LD-9004',
        address: 'Mexico Square, Lideta Sub-City',
        area: 'Lideta',
        lat: 9.0110,
        lon: 38.7445,
        phone: '+251 11 551 9822',
        email: 'mexicolideta@pharmafind.et',
        hours: 'Mon - Sun: 7:30 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'Wheelchair Accessible'],
        repId: 'user_rep_44',
      ),
      makePharmacy(
        id: 'pharm_45',
        name: 'Kenema Pharmacy – Lideta',
        license: 'ET-FDA/LD-9005',
        address: 'Lideta High Court / Tikur Anbessa Area, Lideta Sub-City',
        area: 'Lideta',
        lat: 9.0155,
        lon: 38.7425,
        phone: '+251 11 551 6600',
        email: 'kenema.lideta@pharmafind.et',
        hours: 'Open 24 Hours / 7 Days',
        services: ['Prescription Dispensing', 'Emergency Medication Supply'],
        repId: 'user_rep_45',
      ),

      // 10. Nifas Silk-Lafto (ንፋስ ስልክ ላፍቶ)
      makePharmacy(
        id: 'pharm_46',
        name: 'Kelebet Pharmacy',
        license: 'ET-FDA/NS-1001',
        address: 'Lebu – Jemo Main Road, Nifas Silk-Lafto Sub-City',
        area: 'Nifas Silk-Lafto',
        lat: 8.9520,
        lon: 38.7240,
        phone: '+251 11 471 3305',
        email: 'kelebet@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'Maternal & Child Health'],
        repId: 'user_rep_46',
      ),
      makePharmacy(
        id: 'pharm_47',
        name: 'Abyssinia Pharmacy 1',
        license: 'ET-FDA/NS-1002',
        address: 'Bisrate Gabriel Square, Nifas Silk-Lafto Sub-City',
        area: 'Nifas Silk-Lafto',
        lat: 8.9930,
        lon: 38.7380,
        phone: '+251 11 372 4490',
        email: 'abyssinia1@pharmafind.et',
        hours: 'Mon - Sun: 7:30 AM - 10:30 PM',
        services: ['Prescription Dispensing', 'Cold-Chain Storage'],
        repId: 'user_rep_47',
      ),
      makePharmacy(
        id: 'pharm_48',
        name: 'Hosa Pharmacy',
        license: 'ET-FDA/NS-1003',
        address: 'Mekanisa – Lafto Road, Nifas Silk-Lafto Sub-City',
        area: 'Nifas Silk-Lafto',
        lat: 8.9720,
        lon: 38.7350,
        phone: '+251 11 371 9120',
        email: 'hosa@pharmafind.et',
        hours: 'Mon - Sat: 8:00 AM - 9:30 PM',
        services: ['OTC Products', 'Nutritional Supplements'],
        repId: 'user_rep_48',
      ),
      makePharmacy(
        id: 'pharm_49',
        name: 'Kenema Pharmacy – Nifas Silk',
        license: 'ET-FDA/NS-1004',
        address: 'Nifas Silk / Saris Abo, Nifas Silk-Lafto Sub-City',
        area: 'Nifas Silk-Lafto',
        lat: 8.9560,
        lon: 38.7580,
        phone: '+251 11 442 7810',
        email: 'kenema.nifassilk@pharmafind.et',
        hours: 'Open 24 Hours / 7 Days',
        services: ['Prescription Dispensing', 'Emergency Medication Supply'],
        repId: 'user_rep_49',
      ),
      makePharmacy(
        id: 'pharm_50',
        name: 'Kenema Pharmacy – Gotera',
        license: 'ET-FDA/NS-1005',
        address: 'Gotera Condominium Junction, Nifas Silk-Lafto Sub-City',
        area: 'Nifas Silk-Lafto',
        lat: 8.9860,
        lon: 38.7565,
        phone: '+251 11 466 5511',
        email: 'kenema.gotera@pharmafind.et',
        hours: 'Mon - Sun: 7:30 AM - 10:30 PM',
        services: ['Prescription Dispensing', 'Blood Pressure & Glucose Check'],
        repId: 'user_rep_50',
      ),

      // 11. Yeka (የካ)
      makePharmacy(
        id: 'pharm_51',
        name: 'Wasie Pharmacy',
        license: 'ET-FDA/YK-1101',
        address: 'Megenagna Square, Yeka Sub-City',
        area: 'Yeka',
        lat: 9.0205,
        lon: 38.8015,
        phone: '+251 11 646 8800',
        email: 'wasie@pharmafind.et',
        hours: 'Mon - Sun: 7:30 AM - 10:30 PM',
        services: ['Prescription Dispensing', 'Senior Health Consultation'],
        repId: 'user_rep_51',
      ),
      makePharmacy(
        id: 'pharm_52',
        name: 'Bravo Drug Store',
        license: 'ET-FDA/YK-1102',
        address: 'Signal Square, Yeka Sub-City',
        area: 'Yeka',
        lat: 9.0265,
        lon: 38.7860,
        phone: '+251 11 661 7740',
        email: 'bravo@pharmafind.et',
        hours: 'Mon - Sat: 8:00 AM - 9:30 PM',
        services: ['OTC Products', 'First Aid Equipment'],
        repId: 'user_rep_52',
      ),
      makePharmacy(
        id: 'pharm_53',
        name: 'Meron Pharmacy',
        license: 'ET-FDA/YK-1103',
        address: 'Ferensay Legasion Road, Yeka Sub-City',
        area: 'Yeka',
        lat: 9.0480,
        lon: 38.7890,
        phone: '+251 11 154 2219',
        email: 'meron@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 9:30 PM',
        services: ['Maternal & Child Health', 'Prescription Pickup'],
        repId: 'user_rep_53',
      ),
      makePharmacy(
        id: 'pharm_54',
        name: 'Everyday Pharmacy',
        license: 'ET-FDA/YK-1104',
        address: 'Kotebe – Kara Road, Yeka Sub-City',
        area: 'Yeka',
        lat: 9.0385,
        lon: 38.8220,
        phone: '+251 11 645 9033',
        email: 'everyday@pharmafind.et',
        hours: 'Open 24 Hours / 7 Days',
        services: ['Prescription Dispensing', 'Emergency Medication Supply'],
        repId: 'user_rep_54',
      ),
      makePharmacy(
        id: 'pharm_55',
        name: 'Ami Pharmacy',
        license: 'ET-FDA/YK-1105',
        address: 'Shola / Yeka Abado Corridor, Yeka Sub-City',
        area: 'Yeka',
        lat: 9.0325,
        lon: 38.7795,
        phone: '+251 11 667 1288',
        email: 'ami@pharmafind.et',
        hours: 'Mon - Sun: 8:00 AM - 10:00 PM',
        services: ['Prescription Dispensing', 'Baby Care Products'],
        repId: 'user_rep_55',
      ),

      // Test Case Pharmacy: Pending Review -> Must NOT appear in public searches (FR-06)
      Pharmacy(
        id: 'pharm_pending',
        name: 'Green Valley Wellness Pharmacy (Pending)',
        licenseNumber: 'PH-99201-PENDING',
        address: '12 Gardenia Avenue',
        area: 'Kirkos',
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
        area: 'Nifas Silk-Lafto',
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

    // Populate baseline essential-medicine listings for pharmacies 6..55 across all 11 sub-cities
    const baselineMedIds = [
      'med_1',
      'med_2',
      'med_3',
      'med_4',
      'med_5',
      'med_6',
      'med_7',
      'med_8',
      'med_11',
      'med_12',
      'med_13',
      'med_14',
      'med_15',
      'med_16',
      'med_17',
    ];
    for (int i = 6; i <= 55; i++) {
      final medA = baselineMedIds[(i - 1) % baselineMedIds.length];
      final medB = baselineMedIds[(i + 2) % baselineMedIds.length];
      _listings.add(
        PharmacyListing(
          id: 'list_auto_${i}_a',
          pharmacyId: 'pharm_$i',
          medicineId: medA,
          status: i % 5 == 0 ? AvailabilityStatus.limited : AvailabilityStatus.available,
          lastUpdated: now.subtract(Duration(hours: (i % 18) + 1)),
          updatedByUserId: 'user_rep_$i',
          price: 8.50 + (i % 12),
          quantity: i % 5 == 0 ? 4 : 24,
          batchNumber: 'BN-${202600 + i}A',
          expiryDate: now.add(Duration(days: i % 7 == 0 ? 18 : 240)),
        ),
      );
      _listings.add(
        PharmacyListing(
          id: 'list_auto_${i}_b',
          pharmacyId: 'pharm_$i',
          medicineId: medB,
          status: AvailabilityStatus.available,
          lastUpdated: now.subtract(Duration(hours: (i % 10) + 2)),
          updatedByUserId: 'user_rep_$i',
          price: 5.00 + (i % 9),
          quantity: 30,
          batchNumber: 'BN-${202600 + i}B',
          expiryDate: now.add(const Duration(days: 300)),
        ),
      );
    }

    // 4. Information Reports (Sample for Admin moderation queue)
    _reports.addAll([
      InformationReport(
        id: 'rep_1',
        pharmacyId: 'pharm_4',
        medicineId: 'med_1',
        reportedByUserId: 'user_customer_1',
        reason: 'Medicine out of stock despite "Available" listing',
        description:
            'I visited St. Lalibela Pharmacy today and staff told me Amoxicillin 500mg has been out of stock since last week.',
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

    // 6. Initial Pharmacy Reviews & Notifications
    _reviews.addAll([
      PharmacyReview(
        id: 'rev_init_1',
        pharmacyId: 'pharm_1',
        userId: 'user_customer_1',
        userName: 'John Doe',
        rating: 5,
        comment: '24-hour service is reliable and pharmacists are very helpful.',
        createdAt: now.subtract(const Duration(days: 3)),
      ),
      PharmacyReview(
        id: 'rev_init_2',
        pharmacyId: 'pharm_16',
        userId: 'user_customer_1',
        userName: 'John Doe',
        rating: 4,
        comment: 'Good stock availability and clean dispensary.',
        createdAt: now.subtract(const Duration(days: 6)),
      ),
    ]);

    _notifications.addAll([
      AppNotification(
        id: 'notif_init_1',
        userId: 'all',
        type: NotificationType.general,
        title: 'Welcome to PharmaFind',
        message: 'Search medicines across 55 pharmacies in all 11 Addis Ababa sub-cities.',
        createdAt: now.subtract(const Duration(hours: 12)),
      ),
      AppNotification(
        id: 'notif_init_2',
        userId: 'pharmacy:pharm_1',
        type: NotificationType.lowStockAlert,
        title: 'Inventory Reminder',
        message: 'Review batch expiration dates and stock counts in Manage Listings.',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
    ]);
  }
}
