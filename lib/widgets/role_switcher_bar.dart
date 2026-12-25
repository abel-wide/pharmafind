import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';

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
            child: DropdownButtonHideUnderline(
              child: DropdownButton<UserRole>(
                value: currentRole,
                isDense: true,
                isExpanded: true,
                dropdownColor: const Color(0xFF1E293B),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
                icon: const Icon(Icons.arrow_drop_down, color: Colors.amberAccent),
                items: UserRole.values.map((role) {
                  return DropdownMenuItem<UserRole>(
                    value: role,
                    child: Text(
                      _roleLabel(role, lang),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: role == currentRole ? Colors.amberAccent : Colors.white,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (UserRole? newRole) {
                  if (newRole != null) {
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
                  }
                },
              ),
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: lang.toggleLanguage,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF0F766E),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.language, size: 13, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(
                    lang.isAmharic ? 'አማ | EN' : 'EN | አማ',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
