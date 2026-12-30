import 'package:flutter/material.dart';
import '../models/notification_model.dart';
import '../models/user_model.dart';
import '../services/database_service.dart';
import '../services/language_service.dart';

class NotificationsSheet extends StatelessWidget {
  final User user;
  final DatabaseService dbService;

  const NotificationsSheet({
    super.key,
    required this.user,
    required this.dbService,
  });

  static void show(
    BuildContext context, {
    required User user,
    required DatabaseService dbService,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.35,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, __) => NotificationsSheet(user: user, dbService: dbService),
      ),
    );
  }

  IconData _iconForType(NotificationType type) {
    switch (type) {
      case NotificationType.reservationUpdate:
        return Icons.receipt_long_rounded;
      case NotificationType.lowStockAlert:
        return Icons.inventory_2_outlined;
      case NotificationType.expiryAlert:
        return Icons.event_busy_outlined;
      case NotificationType.pharmacyApproval:
        return Icons.verified_outlined;
      case NotificationType.general:
        return Icons.notifications_active_outlined;
    }
  }

  Color _colorForType(NotificationType type) {
    switch (type) {
      case NotificationType.reservationUpdate:
        return const Color(0xFF0F766E);
      case NotificationType.lowStockAlert:
        return Colors.orange.shade700;
      case NotificationType.expiryAlert:
        return Colors.red.shade700;
      case NotificationType.pharmacyApproval:
        return const Color(0xFF1D4ED8);
      case NotificationType.general:
        return const Color(0xFF475569);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAm = LanguageService().isAmharic;
    final items = dbService.getNotificationsForUser(user);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.notifications_rounded, color: Color(0xFF0F766E)),
                  const SizedBox(width: 8),
                  Text(
                    isAm ? 'ማሳወቂያዎች' : 'Notifications',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => dbService.markAllNotificationsRead(user),
                child: Text(isAm ? 'ሁሉንም እንዳነበብኩ ምልክት አድርግ' : 'Mark all read'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Text(
                    isAm ? 'ምንም ማሳወቂያ የለም' : 'No notifications yet',
                    style: const TextStyle(color: Colors.grey),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final n = items[index];
                    final color = _colorForType(n.type);
                    return InkWell(
                      onTap: () => dbService.markNotificationRead(n.id),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: n.isRead ? Colors.white : const Color(0xFFF0FDFA),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: n.isRead
                                ? const Color(0xFFE2E8F0)
                                : const Color(0xFF99F6E4),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: color.withOpacity(0.12),
                              child: Icon(_iconForType(n.type), color: color, size: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          n.title,
                                          style: TextStyle(
                                            fontWeight: n.isRead
                                                ? FontWeight.w600
                                                : FontWeight.bold,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                      if (!n.isRead)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF0F766E),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    n.message,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
