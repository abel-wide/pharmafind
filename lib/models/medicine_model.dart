enum ReviewStatus {
  pending,
  approved,
  rejected,
}

extension ReviewStatusExtension on ReviewStatus {
  String get displayName {
    switch (this) {
      case ReviewStatus.pending:
        return 'Pending Review';
      case ReviewStatus.approved:
        return 'Approved';
      case ReviewStatus.rejected:
        return 'Needs Correction';
    }
  }
}

class MedicineProduct {
  final String id;
  final String genericName;
  final String brandName;
  final String strength; // e.g. "500 mg", "250 mg/5ml"
  final String dosageForm; // e.g. "Tablet", "Capsule", "Syrup", "Suspension"
  final String manufacturer;
  final String? manufacturingCountry; // If null or empty, display "Not confirmed"
  final String? educationalDescription;
  final String? educationalSource;
  final ReviewStatus educationalReviewStatus;
  final String? category; // e.g. "Antibiotics", "Analgesics", "Antidiabetic"
  final DateTime createdAt;

  MedicineProduct({
    required this.id,
    required this.genericName,
    required this.brandName,
    required this.strength,
    required this.dosageForm,
    required this.manufacturer,
    this.manufacturingCountry,
    this.educationalDescription,
    this.educationalSource,
    this.educationalReviewStatus = ReviewStatus.pending,
    this.category,
    required this.createdAt,
  });

  /// Business Rule: Unknown manufacturing country must be shown as "Not confirmed"
  String get countryDisplay {
    if (manufacturingCountry == null || manufacturingCountry!.trim().isEmpty) {
      return 'Not confirmed';
    }
    return manufacturingCountry!;
  }

  bool get isCountryConfirmed =>
      manufacturingCountry != null && manufacturingCountry!.trim().isNotEmpty;

  /// Business Rule: Educational descriptions shall be published only after review approval
  bool get hasApprovedEducationalInfo =>
      educationalReviewStatus == ReviewStatus.approved &&
      educationalDescription != null &&
      educationalDescription!.trim().isNotEmpty;

  MedicineProduct copyWith({
    String? id,
    String? genericName,
    String? brandName,
    String? strength,
    String? dosageForm,
    String? manufacturer,
    String? manufacturingCountry,
    String? educationalDescription,
    String? educationalSource,
    ReviewStatus? educationalReviewStatus,
    String? category,
    DateTime? createdAt,
  }) {
    return MedicineProduct(
      id: id ?? this.id,
      genericName: genericName ?? this.genericName,
      brandName: brandName ?? this.brandName,
      strength: strength ?? this.strength,
      dosageForm: dosageForm ?? this.dosageForm,
      manufacturer: manufacturer ?? this.manufacturer,
      manufacturingCountry: manufacturingCountry ?? this.manufacturingCountry,
      educationalDescription:
          educationalDescription ?? this.educationalDescription,
      educationalSource: educationalSource ?? this.educationalSource,
      educationalReviewStatus:
          educationalReviewStatus ?? this.educationalReviewStatus,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
