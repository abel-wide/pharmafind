import 'package:flutter/foundation.dart';
import '../models/user_model.dart';

class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  // Demo accounts pre-configured for evaluation & testing
  static final User visitorUser = User(
    id: 'user_visitor',
    displayName: 'Guest Visitor',
    email: '',
    role: UserRole.visitor,
    createdAt: DateTime.now(),
  );

  static final User customerUser = User(
    id: 'user_customer_1',
    displayName: 'John Doe',
    email: 'john.customer@pharmafind.app',
    role: UserRole.customer,
    createdAt: DateTime.now().subtract(const Duration(days: 30)),
  );

  static final User pharmacyRepUser = User(
    id: 'user_rep_1',
    displayName: 'Dr. Sarah Jenkins',
    email: 'dr.sarah@citycenterpharmacy.com',
    role: UserRole.pharmacyRep,
    linkedPharmacyId: 'pharm_1', // Linked to City Center Pharmacy
    createdAt: DateTime.now().subtract(const Duration(days: 60)),
  );

  static final User adminUser = User(
    id: 'user_admin_1',
    displayName: 'System Admin Alex',
    email: 'admin@pharmafind.app',
    role: UserRole.admin,
    createdAt: DateTime.now().subtract(const Duration(days: 120)),
  );

  static final User reviewerUser = User(
    id: 'user_reviewer_1',
    displayName: 'Pharm. Marcus Chen (Reviewer)',
    email: 'marcus.reviewer@moh.gov',
    role: UserRole.contentReviewer,
    createdAt: DateTime.now().subtract(const Duration(days: 90)),
  );

  User _currentUser = visitorUser;

  User get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser.role != UserRole.visitor;

  /// Quick role switcher for testing and prototype evaluation
  void switchDemoRole(UserRole targetRole) {
    switch (targetRole) {
      case UserRole.visitor:
        _currentUser = visitorUser;
        break;
      case UserRole.customer:
        _currentUser = customerUser;
        break;
      case UserRole.pharmacyRep:
        _currentUser = pharmacyRepUser;
        break;
      case UserRole.admin:
        _currentUser = adminUser;
        break;
      case UserRole.contentReviewer:
        _currentUser = reviewerUser;
        break;
    }
    notifyListeners();
  }

  void loginAs(User user) {
    _currentUser = user;
    notifyListeners();
  }

  bool loginWithEmail(String email, String password) {
    final lower = email.trim().toLowerCase();
    if (lower.contains('admin')) {
      _currentUser = adminUser;
    } else if (lower.contains('rep') || lower.contains('pharmacy')) {
      _currentUser = pharmacyRepUser;
    } else if (lower.contains('review')) {
      _currentUser = reviewerUser;
    } else {
      _currentUser = User(
        id: 'user_${DateTime.now().millisecondsSinceEpoch}',
        displayName: email.split('@').first,
        email: email,
        role: UserRole.customer,
        createdAt: DateTime.now(),
      );
    }
    notifyListeners();
    return true;
  }

  String? _pendingVerificationCode;
  String? _pendingEmail;

  static bool isValidEmail(String email) {
    final regex = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[\w\-]{2,}$');
    return regex.hasMatch(email.trim());
  }

  /// Generates a 6-digit verification code for email verification during registration.
  String requestEmailVerificationCode(String email) {
    final code = (100000 + (DateTime.now().millisecondsSinceEpoch % 900000)).toString();
    _pendingVerificationCode = code;
    _pendingEmail = email.trim().toLowerCase();
    return code;
  }

  bool verifyEmailCode(String email, String enteredCode) {
    return _pendingEmail == email.trim().toLowerCase() &&
        _pendingVerificationCode != null &&
        _pendingVerificationCode == enteredCode.trim();
  }

  void registerCustomer({required String name, required String email}) {
    _currentUser = User(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      displayName: name,
      email: email,
      role: UserRole.customer,
      createdAt: DateTime.now(),
    );
    _pendingVerificationCode = null;
    _pendingEmail = null;
    notifyListeners();
  }

  void logout() {
    _currentUser = visitorUser;
    notifyListeners();
  }

  // --- Security & Permission Checks (Section 3.12) ---

  /// FR-07: Representatives shall update only their own pharmacy information
  bool canManagePharmacy(String pharmacyId) {
    if (_currentUser.isAdmin) return true;
    if (_currentUser.isPharmacyRep && _currentUser.linkedPharmacyId == pharmacyId) {
      return true;
    }
    return false;
  }

  /// FR-05 & FR-19: Admin authorization check
  bool get canAdministerPlatform => _currentUser.isAdmin;

  /// FR-20: Content reviewer authorization check
  bool get canReviewEducationalContent =>
      _currentUser.isAdmin || _currentUser.isContentReviewer;

  /// FR-17 & FR-18: Registered customer actions
  bool get canBookmarkOrReport =>
      _currentUser.isCustomer ||
      _currentUser.isPharmacyRep ||
      _currentUser.isAdmin ||
      _currentUser.isContentReviewer;
}
