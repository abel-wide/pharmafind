enum UserRole {
  visitor,
  customer,
  pharmacyRep,
  admin,
  superAdmin,
  contentReviewer,
}

extension UserRoleExtension on UserRole {
  String get displayName {
    switch (this) {
      case UserRole.visitor:
        return 'Visitor / Medicine Seeker';
      case UserRole.customer:
        return 'Registered Customer';
      case UserRole.pharmacyRep:
        return 'Pharmacy Representative';
      case UserRole.admin:
        return 'System Administrator';
      case UserRole.superAdmin:
        return 'Super Administrator';
      case UserRole.contentReviewer:
        return 'Content Reviewer';
    }
  }

  String get shortName {
    switch (this) {
      case UserRole.visitor:
        return 'Visitor';
      case UserRole.customer:
        return 'Customer';
      case UserRole.pharmacyRep:
        return 'Pharmacy Rep';
      case UserRole.admin:
        return 'Admin';
      case UserRole.superAdmin:
        return 'Super Admin';
      case UserRole.contentReviewer:
        return 'Reviewer';
    }
  }
}

class User {
  final String id;
  final String displayName;
  final String email;
  final UserRole role;
  final String? linkedPharmacyId;
  final DateTime createdAt;

  User({
    required this.id,
    required this.displayName,
    required this.email,
    required this.role,
    this.linkedPharmacyId,
    required this.createdAt,
  });

  bool get isVisitor => role == UserRole.visitor;
  bool get isCustomer => role == UserRole.customer;
  bool get isPharmacyRep => role == UserRole.pharmacyRep;
  bool get isSuperAdmin => role == UserRole.superAdmin;
  bool get isAdmin => role == UserRole.admin || role == UserRole.superAdmin;
  bool get isContentReviewer => role == UserRole.contentReviewer;

  User copyWith({
    String? id,
    String? displayName,
    String? email,
    UserRole? role,
    String? linkedPharmacyId,
    DateTime? createdAt,
  }) {
    return User(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      role: role ?? this.role,
      linkedPharmacyId: linkedPharmacyId ?? this.linkedPharmacyId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
