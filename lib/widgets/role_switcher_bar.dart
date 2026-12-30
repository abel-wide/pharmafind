import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import 'custom_dropdown.dart';
import 'language_selector_button.dart';

class RoleSwitcherBar extends StatelessWidget {
  final AuthService authService;

  const RoleSwitcherBar({super.key, required this.authService});

  String _roleLabel(UserRole role, LanguageService lang) {
    switch (role) {
      case UserRole.visitor:
        return lang.t('role_visitor');
      case UserRole.customer:
        return lang.t('role_customer');
      case UserRole.pharmacyRep:
        return lang.t('role_rep');
      case UserRole.admin:
        return lang.t('role_admin');
      case UserRole.superAdmin:
        return lang.t('role_super_admin');
      case UserRole.contentReviewer:
        return lang.t('role_reviewer');
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentRole = authService.currentUser.role;
    final lang = LanguageService();
    final isNarrow = MediaQuery.sizeOf(context).width < 360;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      color: const Color(0xFF0F172A),
      child: Row(
        children: [
          const Icon(Icons.swap_horiz_rounded, color: Colors.amberAccent, size: 17),
          const SizedBox(width: 6),
          if (!isNarrow) ...[
            Text(
              lang.t('actor_role'),
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: CustomDropdown<UserRole>(
              value: currentRole,
              accentColor: Colors.amber,
              backgroundColor: const Color(0xFF1E293B),
              borderColor: const Color(0xFF334155),
              textColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              borderRadius: 8,
              headerTitle: lang.t('actor_role'),
              options: UserRole.values.map((role) {
                return CustomDropdownOption<UserRole>(
                  value: role,
                  label: _roleLabel(role, lang),
                  icon: Icons.person_outline_rounded,
                  accentColor: const Color(0xFF0F766E),
                );
              }).toList(),
              onChanged: (newRole) {
                authService.switchDemoRole(newRole);
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '${_roleLabel(newRole, lang)} (${authService.currentUser.displayName})',
                    ),
                    duration: const Duration(seconds: 2),
                    backgroundColor: const Color(0xFF0F766E),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 6),
          const LanguageSelectorButton(compact: true, darkSurface: true),
        ],
      ),
    );
  }
}
