enum ReportStatus {
  pending,
  resolved,
  dismissed,
}

extension ReportStatusExtension on ReportStatus {
  String get displayName {
    switch (this) {
      case ReportStatus.pending:
        return 'Pending Review';
      case ReportStatus.resolved:
        return 'Resolved';
      case ReportStatus.dismissed:
        return 'Dismissed';
    }
  }
}

class InformationReport {
  final String id;
  final String pharmacyId;
  final String? medicineId;
  final String reportedByUserId;
  final String reason; // e.g. "Medicine out of stock despite 'Available' status", "Incorrect phone number"
  final String description;
  final ReportStatus status;
  final String? adminResolutionNotes;
  final DateTime createdAt;
  final DateTime? resolvedAt;

  InformationReport({
    required this.id,
    required this.pharmacyId,
    this.medicineId,
    required this.reportedByUserId,
    required this.reason,
    required this.description,
    this.status = ReportStatus.pending,
    this.adminResolutionNotes,
    required this.createdAt,
    this.resolvedAt,
  });

  InformationReport copyWith({
    String? id,
    String? pharmacyId,
    String? medicineId,
    String? reportedByUserId,
    String? reason,
    String? description,
    ReportStatus? status,
    String? adminResolutionNotes,
    DateTime? createdAt,
    DateTime? resolvedAt,
  }) {
    return InformationReport(
      id: id ?? this.id,
      pharmacyId: pharmacyId ?? this.pharmacyId,
      medicineId: medicineId ?? this.medicineId,
      reportedByUserId: reportedByUserId ?? this.reportedByUserId,
      reason: reason ?? this.reason,
      description: description ?? this.description,
      status: status ?? this.status,
      adminResolutionNotes: adminResolutionNotes ?? this.adminResolutionNotes,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }
}

class SavedItem {
  final String id;
  final String userId;
  final String itemId; // Either medicineId or pharmacyId
  final String itemType; // 'medicine' or 'pharmacy'
  final DateTime savedAt;

  SavedItem({
    required this.id,
    required this.userId,
    required this.itemId,
    required this.itemType,
    required this.savedAt,
  });
}
