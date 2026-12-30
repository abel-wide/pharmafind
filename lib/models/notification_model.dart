enum NotificationType {
  reservationUpdate,
  lowStockAlert,
  expiryAlert,
  pharmacyApproval,
  general,
}

class AppNotification {
  final String id;
  final String userId; // Specific user ID or 'all' / 'pharmacy:<pharmacyId>'
  final NotificationType type;
  final String title;
  final String message;
  final DateTime createdAt;
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
  });

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      userId: userId,
      type: type,
      title: title,
      message: message,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
    );
  }
}
