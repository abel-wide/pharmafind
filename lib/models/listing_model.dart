enum AvailabilityStatus {
  available,
  limited,
  unavailable,
  notRecentlyConfirmed,
}

extension AvailabilityStatusExtension on AvailabilityStatus {
  String get displayName {
    switch (this) {
      case AvailabilityStatus.available:
        return 'Available';
      case AvailabilityStatus.limited:
        return 'Limited Availability';
      case AvailabilityStatus.unavailable:
        return 'Unavailable';
      case AvailabilityStatus.notRecentlyConfirmed:
        return 'Not Recently Confirmed';
    }
  }

  /// Text indicator symbol to ensure accessibility without relying strictly on color
  String get accessibilitySymbol {
    switch (this) {
      case AvailabilityStatus.available:
        return '[✓ In Stock]';
      case AvailabilityStatus.limited:
        return '[! Low Stock]';
      case AvailabilityStatus.unavailable:
        return '[✕ Out of Stock]';
      case AvailabilityStatus.notRecentlyConfirmed:
        return '[? Unconfirmed]';
    }
  }
}

class PharmacyListing {
  final String id;
  final String pharmacyId;
  final String medicineId;
  final AvailabilityStatus status;
  final DateTime lastUpdated;
  final String updatedByUserId;
  final double? price; // Optional indicative price
  final String? notes; // e.g. "Pack of 30 tablets", "Requires valid prescription"

  PharmacyListing({
    required this.id,
    required this.pharmacyId,
    required this.medicineId,
    required this.status,
    required this.lastUpdated,
    required this.updatedByUserId,
    this.price,
    this.notes,
  });

  /// Business Rule: Freshness period check (48 hours threshold)
  bool isFresh({Duration freshnessThreshold = const Duration(hours: 48)}) {
    return DateTime.now().difference(lastUpdated) <= freshnessThreshold;
  }

  /// Warning message if listing exceeds freshness threshold
  bool get needsFreshnessWarning => !isFresh();

  PharmacyListing copyWith({
    String? id,
    String? pharmacyId,
    String? medicineId,
    AvailabilityStatus? status,
    DateTime? lastUpdated,
    String? updatedByUserId,
    double? price,
    String? notes,
  }) {
    return PharmacyListing(
      id: id ?? this.id,
      pharmacyId: pharmacyId ?? this.pharmacyId,
      medicineId: medicineId ?? this.medicineId,
      status: status ?? this.status,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      updatedByUserId: updatedByUserId ?? this.updatedByUserId,
      price: price ?? this.price,
      notes: notes ?? this.notes,
    );
  }
}
