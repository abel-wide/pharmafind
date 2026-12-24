class ActivityLog {
  final String id;
  final String userId;
  final String userDisplayName;
  final String actionType; // e.g. "PHARMACY_REGISTRATION", "ADMIN_APPROVAL", "AVAILABILITY_UPDATE", "REPORT_SUBMISSION", "EDUCATIONAL_REVIEW"
  final String description;
  final DateTime timestamp;

  ActivityLog({
    required this.id,
    required this.userId,
    required this.userDisplayName,
    required this.actionType,
    required this.description,
    required this.timestamp,
  });
}
