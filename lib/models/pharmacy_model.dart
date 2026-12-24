enum PharmacyStatus {
  pending,
  approved,
  rejected,
  suspended,
}

extension PharmacyStatusExtension on PharmacyStatus {
  String get displayName {
    switch (this) {
      case PharmacyStatus.pending:
        return 'Pending Review';
      case PharmacyStatus.approved:
        return 'Approved & Active';
      case PharmacyStatus.rejected:
        return 'Rejected';
      case PharmacyStatus.suspended:
        return 'Suspended';
    }
  }

  bool get isPubliclyVisible => this == PharmacyStatus.approved;
}

class Pharmacy {
  final String id;
  final String name;
  final String licenseNumber;
  final String address;
  final String area;
  final double latitude;
  final double longitude;
  final String phone;
  final String email;
  final String openingHours;
  final List<String> services;
  final PharmacyStatus status;
  final String? adminReviewNotes;
  final String representativeUserId;
  final DateTime createdAt;
  final DateTime updatedAt;

  Pharmacy({
    required this.id,
    required this.name,
    required this.licenseNumber,
    required this.address,
    required this.area,
    required this.latitude,
    required this.longitude,
    required this.phone,
    required this.email,
    required this.openingHours,
    required this.services,
    this.status = PharmacyStatus.pending,
    this.adminReviewNotes,
    required this.representativeUserId,
    required this.createdAt,
    required this.updatedAt,
  });

  Pharmacy copyWith({
    String? id,
    String? name,
    String? licenseNumber,
    String? address,
    String? area,
    double? latitude,
    double? longitude,
    String? phone,
    String? email,
    String? openingHours,
    List<String>? services,
    PharmacyStatus? status,
    String? adminReviewNotes,
    String? representativeUserId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Pharmacy(
      id: id ?? this.id,
      name: name ?? this.name,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      address: address ?? this.address,
      area: area ?? this.area,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      openingHours: openingHours ?? this.openingHours,
      services: services ?? this.services,
      status: status ?? this.status,
      adminReviewNotes: adminReviewNotes ?? this.adminReviewNotes,
      representativeUserId: representativeUserId ?? this.representativeUserId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
