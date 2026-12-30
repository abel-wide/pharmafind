import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../services/auth_service.dart';
import '../../services/language_service.dart';

class RegisterScreen extends StatefulWidget {
  final AuthService authService;

  const RegisterScreen({super.key, required this.authService});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _otpController = TextEditingController();

  bool _awaitingEmailVerification = false;
  bool _isSendingCode = false;
  bool _isVerifying = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _verificationError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendVerificationCode() async {
    if (!_awaitingEmailVerification && !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final email = _emailController.text.trim();
    final name = _nameController.text.trim();

    setState(() {
      _isSendingCode = true;
      _verificationError = null;
    });

    final result = await widget.authService.sendRealEmailVerificationCode(
      email: email,
      name: name,
    );

    if (!mounted) return;
    setState(() {
      _isSendingCode = false;
      if (result.success) {
        _awaitingEmailVerification = true;
      } else {
        _verificationError = result.errorMessage;
      }
    });
  }

  Future<void> _verifyAndCreateAccount() async {
    final lang = LanguageService();
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final enteredCode = _otpController.text.trim();

    if (enteredCode.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang.isAmharic
                ? 'እባክዎ ባለ 6-አሃዝ የማረጋገጫ ኮድ ያስገቡ።'
                : 'Please enter the 6-digit verification code sent to your email.',
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }

    setState(() {
      _isVerifying = true;
      _verificationError = null;
    });

    final result = await widget.authService.verifyRealEmailCode(
      email: email,
      code: enteredCode,
    );

    if (!mounted) return;
    setState(() => _isVerifying = false);

    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.errorMessage ??
                (lang.isAmharic
                    ? 'የገባው የማረጋገጫ ኮድ ትክክል አይደለም።'
                    : 'Invalid verification code. Please check your email.'),
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }

    widget.authService.registerCustomer(name: name, email: email);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          lang.isAmharic
              ? 'ኢሜይልዎ ተረጋግጧል! ለ$name መለያ ተፈጥሯል።'
              : 'Email verified! Account created for $name.',
        ),
        backgroundColor: const Color(0xFF0F766E),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService();
    final isAm = lang.isAmharic;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAm ? 'የደንበኛ ምዝገባ እና ማረጋገጫ' : 'Customer Registration & Verification',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SvgPicture.asset(
                    'assets/icons/verified_shield.svg',
                    width: 36,
                    height: 36,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lang.t('create_account'),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          isAm
                              ? 'መለያዎን ከመፍጠርዎ በፊት ኢሜይልዎ እና መረጃዎ ይረጋገጣል።'
                              : 'Your name and email address are verified before account creation.',
                          style: const TextStyle(color: Colors.grey, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              TextFormField(
                controller: _nameController,
                enabled: !_awaitingEmailVerification,
                decoration: InputDecoration(
                  labelText: lang.t('display_name_label'),
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.person_outline),
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 3) {
                    return isAm
                        ? 'እባክዎ ቢያንስ 3 ፊደላት ያለው ሙሉ ስም ያስገቡ'
                        : 'Please enter your full name (at least 3 characters)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _emailController,
                enabled: !_awaitingEmailVerification,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: lang.t('email_label'),
                  hintText: 'name@example.com',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
                validator: (value) {
                  if (value == null || !AuthService.isValidEmail(value)) {
                    return isAm
                        ? 'እባክዎ ትክክለኛ የኢሜይል አድራሻ ያስገቡ'
                        : 'Please enter a valid email address (e.g. name@domain.com)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _passwordController,
                enabled: !_awaitingEmailVerification,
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
                        ? (isAm ? 'የይለፍ ቃል አሳይ' : 'Show password')
                        : (isAm ? 'የይለፍ ቃል ደብቅ' : 'Hide password'),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.length < 6) {
                    return isAm
                        ? 'የይለፍ ቃል ቢያንስ 6 ቁምፊዎች መሆን አለበት'
                        : 'Password must be at least 6 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _confirmPasswordController,
                enabled: !_awaitingEmailVerification,
                obscureText: _obscureConfirmPassword,
                decoration: InputDecoration(
                  labelText: isAm ? 'የይለፍ ቃል ያረጋግጡ' : 'Confirm Password',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.lock_reset_outlined),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    tooltip: _obscureConfirmPassword
                        ? (isAm ? 'የይለፍ ቃል አሳይ' : 'Show password')
                        : (isAm ? 'የይለፍ ቃል ደብቅ' : 'Hide password'),
                    onPressed: () => setState(
                      () =>
                          _obscureConfirmPassword = !_obscureConfirmPassword,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value != _passwordController.text) {
                    return isAm
                        ? 'የይለፍ ቃሎቹ አይመሳሰሉም'
                        : 'Passwords do not match';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              if (_verificationError != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Text(
                    _verificationError!,
                    style: const TextStyle(
                      color: Color(0xFF991B1B),
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],

              if (!_awaitingEmailVerification)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _isSendingCode ? null : _sendVerificationCode,
                    icon: _isSendingCode
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.mark_email_read_outlined),
                    label: Text(
                      _isSendingCode
                          ? (isAm ? 'ኮድ በመላክ ላይ...' : 'Sending Code...')
                          : (isAm
                              ? 'የኢሜይል ማረጋገጫ ኮድ ላክ'
                              : 'Send Email Verification Code'),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                )
              else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF86EFAC)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAm
                            ? 'ባለ 6-አሃዝ የማረጋገጫ ኮድ ወደ ${_emailController.text.trim()} ተልኳል።'
                            : 'A 6-digit verification code was sent to ${_emailController.text.trim()}.',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Color(0xFF166534),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isAm
                            ? 'እባክዎ የኢሜይል ሳጥንዎን (Inbox ወይም Spam) ያረጋግጡ።'
                            : 'Please check your email inbox (or spam folder) and enter the code below.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: InputDecoration(
                    labelText: isAm ? 'ባለ 6-አሃዝ ማረጋገጫ ኮድ' : '6-Digit Verification Code',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.verified_user_outlined),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _isSendingCode ? null : _sendVerificationCode,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: Text(
                      _isSendingCode
                          ? (isAm ? 'በመላክ ላይ...' : 'Sending...')
                          : (isAm ? 'ኮድ እንደገና ላክ' : 'Resend Code'),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isVerifying
                            ? null
                            : () {
                                setState(() {
                                  _awaitingEmailVerification = false;
                                  _verificationError = null;
                                  _otpController.clear();
                                });
                              },
                        child: Text(isAm ? 'መረጃ ቀይር' : 'Edit Info'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F766E),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _isVerifying ? null : _verifyAndCreateAccount,
                          child: _isVerifying
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  isAm ? 'አረጋግጥና መለያ ፍጠር' : 'Verify & Create Account',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
