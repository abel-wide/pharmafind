import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class RoleSwitcherBar extends StatelessWidget {
  final AuthService authService;

  const RoleSwitcherBar({super.key, required this.authService});

  @override
  Widget build(BuildContext context) {
    final currentRole = authService.currentUser.role;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: const Color(0xFF0F172A), // Dark slate bar
      child: Row(
        children: [
          const Icon(Icons.swap_horiz_rounded, color: Colors.amberAccent, size: 18),
          const SizedBox(width: 8),
          const Text(
            'Actor Role:',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<UserRole>(
                value: currentRole,
                isDense: true,
                dropdownColor: const Color(0xFF1E293B),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
                icon: const Icon(Icons.arrow_drop_down, color: Colors.amberAccent),
                items: UserRole.values.map((role) {
                  return DropdownMenuItem<UserRole>(
                    value: role,
                    child: Text(
                      role.displayName,
                      style: TextStyle(
                        color: role == currentRole ? Colors.amberAccent : Colors.white,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (newRole) {
                  if (newRole != null) {
                    authService.switchDemoRole(newRole);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Switched view to: ${newRole.displayName}'),
                        duration: const Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
            ),
          ),
          if (authService.isAuthenticated)
            InkWell(
              onTap: () => authService.logout(),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 14, color: Colors.redAccent),
                    SizedBox(width: 4),
                    Text(
                      'Reset',
                      style: TextStyle(color: Colors.redAccent, fontSize: 11),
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
