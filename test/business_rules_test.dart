import 'package:flutter_test/flutter_test.dart';
import 'package:pharmafind/models/user_model.dart';
import 'package:pharmafind/models/pharmacy_model.dart';
import 'package:pharmafind/models/medicine_model.dart';
import 'package:pharmafind/models/listing_model.dart';
import 'package:pharmafind/models/reservation_model.dart';
import 'package:pharmafind/services/database_service.dart';
import 'package:pharmafind/services/auth_service.dart';
import 'package:pharmafind/services/location_service.dart';

void main() {
  group('Section 3.13 Testing and Acceptance Criteria Verification', () {
    late DatabaseService db;
    late AuthService auth;
    late LocationService location;

    setUp(() {
      db = DatabaseService();
      auth = AuthService();
      location = LocationService();
    });

    test('Test 1 [FR-01]: Visitor searches without signing in', () {
      expect(auth.currentUser.role, equals(UserRole.visitor));
      // Public search remains available and returns results without requiring auth
      final results = db.searchMedicines(query: 'Amoxicillin');
      expect(results.isNotEmpty, isTrue);
      expect(results.first.genericName, equals('Amoxicillin'));
    });

    test('Test 2 [FR-06]: Unapproved and suspended pharmacies are excluded from public search', () {
      final activePharmacies = db.getActivePharmacies();

      // Ensure pending and suspended pharmacies exist in DB
      final pendingPharm = db.getPharmacy('pharm_pending');
      final suspendedPharm = db.getPharmacy('pharm_suspended');

      expect(pendingPharm, isNotNull);
      expect(pendingPharm!.status, equals(PharmacyStatus.pending));

      expect(suspendedPharm, isNotNull);
      expect(suspendedPharm!.status, equals(PharmacyStatus.suspended));

      // But neither must appear in active public results
      expect(activePharmacies.any((p) => p.id == 'pharm_pending'), isFalse);
      expect(activePharmacies.any((p) => p.id == 'pharm_suspended'), isFalse);

      // Verify listing on unapproved pharmacy is excluded from public medicine listings
      final listings = db.getActiveListingsForMedicine('med_1');
      expect(listings.any((item) => (item['pharmacy'] as Pharmacy).id == 'pharm_pending'), isFalse);
    });

    test('Test 3 [FR-07]: Representative cannot update another pharmacy listing', () {
      final repUser = AuthService.pharmacyRepUser; // linked to pharm_1
      expect(repUser.linkedPharmacyId, equals('pharm_1'));

      // Find a listing belonging to another pharmacy (pharm_2)
      final otherPharmacyListing = db.listings.firstWhere((l) => l.pharmacyId == 'pharm_2');

      // Attempt update as repUser
      final result = db.updateListingAvailability(
        listingId: otherPharmacyListing.id,
        newStatus: AvailabilityStatus.unavailable,
        updatingUser: repUser,
      );

      // Must be denied
      expect(result, isFalse);
    });

    test('Test 4 [FR-10 & FR-11]: Authorized update records timestamp and user', () {
      final repUser = AuthService.pharmacyRepUser; // linked to pharm_1
      final listing = db.listings.firstWhere((l) => l.pharmacyId == 'pharm_1');

      final beforeTime = DateTime.now().subtract(const Duration(seconds: 1));

      final success = db.updateListingAvailability(
        listingId: listing.id,
        newStatus: AvailabilityStatus.limited,
        updatingUser: repUser,
      );

      expect(success, isTrue);
      final updatedListing = db.getListing(listing.id)!;
      expect(updatedListing.status, equals(AvailabilityStatus.limited));
      expect(updatedListing.updatedByUserId, equals(repUser.id));
      expect(updatedListing.lastUpdated.isAfter(beforeTime), isTrue);
    });

    test('Test 5 [Section 3.7 Business Rules]: Unknown manufacturing country displays "Not confirmed"', () {
      final medUnknownCountry = db.getMedicine('med_8'); // Ibuprofen
      expect(medUnknownCountry, isNotNull);
      expect(medUnknownCountry!.manufacturingCountry, isNull);
      expect(medUnknownCountry.countryDisplay, equals('Not confirmed'));
      expect(medUnknownCountry.isCountryConfirmed, isFalse);

      final medConfirmed = db.getMedicine('med_1'); // Amoxicillin UK
      expect(medConfirmed, isNotNull);
      expect(medConfirmed!.countryDisplay, equals('United Kingdom'));
      expect(medConfirmed.isCountryConfirmed, isTrue);
    });

    test('Test 6 [Section 3.7 Business Rules]: Listing older than freshness period triggers warning', () {
      // Outdated listing: list_3 is set to 5 days ago (> 48 hours)
      final outdatedListing = db.getListing('list_3');
      expect(outdatedListing, isNotNull);
      expect(outdatedListing!.needsFreshnessWarning, isTrue);
      expect(outdatedListing.isFresh(), isFalse);

      // Fresh listing: list_1 is set to 1.5 hours ago
      final freshListing = db.getListing('list_1');
      expect(freshListing, isNotNull);
      expect(freshListing!.needsFreshnessWarning, isFalse);
      expect(freshListing.isFresh(), isTrue);
    });

    test('Test 7 [FR-16]: Manual area selection functions without GPS', () {
      expect(location.availableAreas.contains('Addis Ketema'), isTrue);
      expect(location.availableAreas.contains('Bole'), isTrue);
      expect(
        location.localizedArea('Addis Ketema', isAmharic: true),
        equals('አዲስ ከተማ'),
      );
      expect(
        location.localizedArea('Addis Ketema', isAmharic: false),
        equals('Addis Ketema'),
      );
      location.setSelectedArea('Lideta');
      expect(location.currentSelectedArea, equals('Lideta'));

      final filteredPharmacies = db.getActivePharmacies(areaFilter: 'Lideta');
      for (final p in filteredPharmacies) {
        expect(p.area, equals('Lideta'));
      }
    });

    test('Test 8 [FR-20]: Educational content requires reviewer approval', () {
      final pendingProduct = db.getMedicine('med_9'); // Ciprofloxacin
      expect(pendingProduct, isNotNull);
      expect(pendingProduct!.hasApprovedEducationalInfo, isFalse);

      // Content reviewer approves it
      final reviewer = AuthService.reviewerUser;
      final approved = db.reviewEducationalContent(
        medicineId: pendingProduct.id,
        status: ReviewStatus.approved,
        reviewerUser: reviewer,
      );

      expect(approved, isTrue);
      final refreshed = db.getMedicine('med_9')!;
      expect(refreshed.hasApprovedEducationalInfo, isTrue);
    });

    test('Test 9 [Registration Verification]: Email validation and OTP verification work', () {
      expect(AuthService.isValidEmail('invalid-email'), isFalse);
      expect(AuthService.isValidEmail('abel@pharmafind.et'), isTrue);

      final code = auth.requestEmailVerificationCode('abel@pharmafind.et');
      expect(code.length, equals(6));
      expect(auth.verifyEmailCode('abel@pharmafind.et', '000000'), isFalse);
      expect(auth.verifyEmailCode('abel@pharmafind.et', code), isTrue);

      auth.registerCustomer(name: 'Abel', email: 'abel@pharmafind.et');
      expect(auth.currentUser.email, equals('abel@pharmafind.et'));
      expect(auth.currentUser.role, equals(UserRole.customer));
    });

    test('Test 10 [Reservations, Stock Validation, Notifications & Reviews]', () {
      final customer = AuthService.customerUser;
      final rep = AuthService.pharmacyRepUser;
      final listing = db.getListing('list_1')!;
      final initialQty = listing.quantity;

      // Overselling is rejected
      final oversell = db.submitReservation(
        listingId: listing.id,
        quantity: initialQty + 10,
        customer: customer,
      );
      expect(oversell, isNull);

      // Valid reservation decrements stock and creates notifications
      final reservation = db.submitReservation(
        listingId: listing.id,
        quantity: 2,
        customer: customer,
        notes: 'Will pick up this afternoon',
      );
      expect(reservation, isNotNull);
      expect(db.getListing('list_1')!.quantity, equals(initialQty - 2));
      expect(db.getUnreadNotificationCount(customer), greaterThan(0));

      // Rep accepts, then cancels -> stock restored on rejection
      expect(
        db.updateReservationStatus(
          reservationId: reservation!.id,
          newStatus: ReservationStatus.accepted,
          actingUser: rep,
        ),
        isTrue,
      );
      expect(
        db.updateReservationStatus(
          reservationId: reservation.id,
          newStatus: ReservationStatus.rejected,
          actingUser: rep,
        ),
        isTrue,
      );
      expect(db.getListing('list_1')!.quantity, equals(initialQty));

      // Pharmacy review updates average rating
      db.submitPharmacyReview(
        pharmacyId: 'pharm_2',
        user: customer,
        rating: 5,
        comment: 'Fast service',
      );
      expect(db.getAverageRatingForPharmacy('pharm_2'), equals(5.0));
    });

    test('Test 11 [Super Admin RBAC]: Super Admin inherits admin permissions and exclusive flag', () {
      auth.switchDemoRole(UserRole.superAdmin);
      expect(auth.currentUser.role, equals(UserRole.superAdmin));
      expect(auth.currentUser.isSuperAdmin, isTrue);
      expect(auth.currentUser.isAdmin, isTrue);
      expect(auth.canAdministerPlatform, isTrue);

      auth.switchDemoRole(UserRole.admin);
      expect(auth.currentUser.isSuperAdmin, isFalse);
      expect(auth.currentUser.isAdmin, isTrue);

      // Super Admin platform management capabilities
      final superAdmin = AuthService.superAdminUser;
      expect(db.addCategory(name: 'Vaccines', actingUser: superAdmin), isTrue);
      expect(db.categories.contains('Vaccines'), isTrue);
      expect(db.removeCategory(name: 'Vaccines', actingUser: superAdmin), isTrue);

      expect(location.addArea('Kality Industrial'), isTrue);
      expect(location.availableAreas.contains('Kality Industrial'), isTrue);
      expect(location.removeArea('Kality Industrial'), isTrue);

      final addedMed = db.addCatalogMedicine(
        actingUser: superAdmin,
        genericName: 'Zinc Sulfate',
        brandName: 'ZinCare',
        strength: '20 mg',
        dosageForm: 'Tablet',
        manufacturer: 'EPHARM',
        category: 'Vitamins & Supplements',
      );
      expect(addedMed, isNotNull);

      db.updateSystemSettings(
        actingUser: superAdmin,
        requireEmailOtp: false,
        freshnessThresholdHours: 24,
      );
      expect(db.requireEmailOtp, isFalse);
      expect(db.freshnessThresholdHours, equals(24));

      final priceSummary = db.getPriceMonitoringSummary();
      expect(priceSummary['pricedCount'], greaterThan(0));
    });
  });
}
