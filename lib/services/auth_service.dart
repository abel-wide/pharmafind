import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/user_model.dart';

class EmailVerificationResult {
  final bool success;
  final String? errorMessage;

  const EmailVerificationResult({required this.success, this.errorMessage});
}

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

  static final User superAdminUser = User(
    id: 'user_super_admin_1',
    displayName: 'Super Admin Abel',
    email: 'superadmin@pharmafind.app',
    role: UserRole.superAdmin,
    createdAt: DateTime.now().subtract(const Duration(days: 180)),
  );

  static final User reviewerUser = User(
    id: 'user_reviewer_1',
    displayName: 'Pharm. Marcus Chen (Reviewer)',
    email: 'marcus.reviewer@moh.gov',
    role: UserRole.contentReviewer,
    createdAt: DateTime.now().subtract(const Duration(days: 90)),
  );

  User _currentUser = visitorUser;
  final List<User> _managedUsers = [
    superAdminUser,
    adminUser,
    pharmacyRepUser,
    reviewerUser,
    customerUser,
  ];
  final Set<String> _suspendedUserIds = {};

  User get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser.role != UserRole.visitor;
  List<User> get managedUsers => List.unmodifiable(_managedUsers);

  bool isUserSuspended(String userId) => _suspendedUserIds.contains(userId);

  bool updateUserRole({
    required String userId,
    required UserRole newRole,
    required User actingUser,
  }) {
    if (!actingUser.isSuperAdmin) return false;
    final idx = _managedUsers.indexWhere((u) => u.id == userId);
    if (idx == -1) return false;
    _managedUsers[idx] = _managedUsers[idx].copyWith(role: newRole);
    notifyListeners();
    return true;
  }

  bool toggleUserSuspension({
    required String userId,
    required User actingUser,
  }) {
    if (!actingUser.isSuperAdmin || userId == actingUser.id) return false;
    if (_suspendedUserIds.contains(userId)) {
      _suspendedUserIds.remove(userId);
    } else {
      _suspendedUserIds.add(userId);
    }
    notifyListeners();
    return true;
  }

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
      case UserRole.superAdmin:
        _currentUser = superAdminUser;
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
    if (lower.contains('superadmin') || lower.contains('super')) {
      _currentUser = superAdminUser;
    } else if (lower.contains('admin')) {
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

  static String get verificationApiBaseUrl {
    const configured = String.fromEnvironment('VERIFICATION_API_URL');
    if (configured.isNotEmpty) return configured;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  /// Sends a real 6-digit verification code to [email] via the Python SMTP API.
  Future<EmailVerificationResult> sendRealEmailVerificationCode({
    required String email,
    required String name,
  }) async {
    final uri = Uri.parse('$verificationApiBaseUrl/api/send-verification-code');
    try {
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email.trim(),
              'name': name.trim(),
            }),
          )
          .timeout(const Duration(seconds: 25));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['sent'] == true) {
        return const EmailVerificationResult(success: true);
      }
      return EmailVerificationResult(
        success: false,
        errorMessage: data['error']?.toString() ?? 'Failed to send verification email.',
      );
    } catch (e) {
      return EmailVerificationResult(
        success: false,
        errorMessage:
            'Could not reach the email verification server ($verificationApiBaseUrl). '
            'Run: python backend/email_verification_server.py',
      );
    }
  }

  /// Verifies the 6-digit OTP [code] entered by the user against the backend.
  Future<EmailVerificationResult> verifyRealEmailCode({
    required String email,
    required String code,
  }) async {
    final uri = Uri.parse('$verificationApiBaseUrl/api/verify-code');
    try {
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email.trim(),
              'code': code.trim(),
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['verified'] == true) {
        return const EmailVerificationResult(success: true);
      }
      return EmailVerificationResult(
        success: false,
        errorMessage: data['error']?.toString() ?? 'Invalid verification code.',
      );
    } catch (e) {
      return EmailVerificationResult(
        success: false,
        errorMessage:
            'Could not reach the email verification server ($verificationApiBaseUrl).',
      );
    }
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
