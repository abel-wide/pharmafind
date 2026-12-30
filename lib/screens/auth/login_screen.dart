import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/language_service.dart';
import '../../models/user_model.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final AuthService authService;

  const LoginScreen({super.key, required this.authService});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _loginWithForm() {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an email address.')),
      );
      return;
    }

    widget.authService.loginWithEmail(email, _passwordController.text);
    if (Navigator.of(context).canPop()) {
      Navigator.pop(context);
    }
  }

  void _quickLogin(UserRole role) {
    widget.authService.switchDemoRole(role);
    if (Navigator.of(context).canPop()) {
      Navigator.pop(context);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Signed in as: ${role.displayName}'),
        backgroundColor: const Color(0xFF0F766E),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService();
    return Scaffold(
      appBar: AppBar(
        title: Text(lang.t('sign_in_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCCFBF1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.lock_outline, size: 40, color: Color(0xFF0F766E)),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    lang.isAmharic ? 'ወደ መድኃኒት መፈለጊያ ይግቡ' : 'Access PharmaFind',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    lang.isAmharic
                        ? 'መድኃኒቶችን ለማስቀመጥ፣ ዝርዝሮችን ለማስተዳደር ወይም መድረኩን ለመቆጣጠር ይግቡ።'
                        : 'Sign in to bookmark medicines, manage listings, or moderate the platform.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: lang.t('email_label'),
                hintText: 'name@example.com',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: lang.t('password_label'),
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  tooltip: _obscurePassword
                      ? (lang.isAmharic ? 'የይለፍ ቃል አሳይ' : 'Show password')
                      : (lang.isAmharic ? 'የይለፍ ቃል ደብቅ' : 'Hide password'),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
            ),
            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F766E),
                  foregroundColor: Colors.white,
                ),
                onPressed: _loginWithForm,
                child: Text(lang.t('sign_in_btn'), style: const TextStyle(fontSize: 16)),
              ),
            ),

            const SizedBox(height: 16),

            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(lang.isAmharic ? 'መለያ የለዎትም?' : "Don't have an account?"),
                  TextButton(
                    onPressed: () {
                      final route = MaterialPageRoute(
                        builder: (_) =>
                            RegisterScreen(authService: widget.authService),
                      );
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pushReplacement(route);
                      } else {
                        Navigator.of(context).push(route);
                      }
                    },
                    child: Text(lang.isAmharic ? 'እዚህ ይመዝገቡ' : 'Register Here'),
                  ),
                ],
              ),
            ),

            const Divider(height: 36),

            // One-Tap Role Presets for System Evaluation
            const Text(
              'Prototype Evaluation: One-Tap Role Sign-In',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blueGrey),
            ),
            const SizedBox(height: 8),
            _buildQuickRoleTile(
              role: UserRole.visitor,
              name: 'Guest Visitor',
              desc: 'Public browsing, search, view reported availability without signing in (FR-01)',
              color: Colors.grey,
            ),
            _buildQuickRoleTile(
              role: UserRole.customer,
              name: 'Registered Customer (John Doe)',
              desc: 'Save bookmarks, submit inaccurate information reports (FR-17, FR-18)',
              color: const Color(0xFF0284C7),
            ),
            _buildQuickRoleTile(
              role: UserRole.pharmacyRep,
              name: 'Pharmacy Representative (Dr. Sarah)',
              desc: 'Manage City Center Pharmacy listings and reported stock (FR-07, FR-10)',
              color: const Color(0xFF0F766E),
            ),
            _buildQuickRoleTile(
              role: UserRole.admin,
              name: 'System Administrator (Alex)',
              desc: 'Approve registrations, audit logs, moderate reports (FR-05, FR-19, FR-21)',
              color: const Color(0xFFB91C1C),
            ),
            _buildQuickRoleTile(
              role: UserRole.superAdmin,
              name: 'Super Administrator (Abel)',
              desc: 'Full platform control: pharmacies, users, sub-cities, categories & system settings',
              color: const Color(0xFF991B1B),
            ),
            _buildQuickRoleTile(
              role: UserRole.contentReviewer,
              name: 'Content Reviewer (Pharm. Marcus)',
              desc: 'Authorize educational descriptions before publication (FR-20)',
              color: const Color(0xFF7E22CE),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickRoleTile({
    required UserRole role,
    required String name,
    required String desc,
    required Color color,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: color.withOpacity(0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: color.withOpacity(0.2)),
      ),
      child: ListTile(
        dense: true,
        leading: Icon(Icons.account_circle, color: color),
        title: Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color)),
        subtitle: Text(desc, style: const TextStyle(fontSize: 11)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 12),
        onTap: () => _quickLogin(role),
      ),
    );
  }
}
