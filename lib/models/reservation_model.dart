enum ReservationStatus {
  pending,
  accepted,
  rejected,
  readyForPickup,
  collected,
  cancelled,
  expired,
}

extension ReservationStatusExtension on ReservationStatus {
  String displayName({bool isAmharic = false}) {
    if (isAmharic) {
      switch (this) {
        case ReservationStatus.pending:
          return 'በመጠባበቅ ላይ';
        case ReservationStatus.accepted:
          return 'ተቀባይነት አግኝቷል';
        case ReservationStatus.rejected:
          return 'ውድቅ ተደርጓል';
        case ReservationStatus.readyForPickup:
          return 'ለመውሰድ ዝግጁ';
        case ReservationStatus.collected:
          return 'ተወስዷል';
        case ReservationStatus.cancelled:
          return 'ተሰርዟል';
        case ReservationStatus.expired:
          return 'ጊዜው አልፏል';
      }
    }
    switch (this) {
      case ReservationStatus.pending:
        return 'Pending';
      case ReservationStatus.accepted:
        return 'Accepted';
      case ReservationStatus.rejected:
        return 'Rejected';
      case ReservationStatus.readyForPickup:
        return 'Ready for Pickup';
      case ReservationStatus.collected:
        return 'Collected';
      case ReservationStatus.cancelled:
        return 'Cancelled';
      case ReservationStatus.expired:
        return 'Expired';
    }
  }
}

class MedicineReservation {
  final String id;
  final String customerUserId;
  final String customerName;
  final String pharmacyId;
  final String medicineId;
  final String listingId;
  final int quantity;
  final double? unitPrice;
  final ReservationStatus status;
  final String? notes;
  final String? pharmacyResponseNote;
  final DateTime createdAt;
  final DateTime updatedAt;

  const MedicineReservation({
    required this.id,
    required this.customerUserId,
    required this.customerName,
    required this.pharmacyId,
    required this.medicineId,
    required this.listingId,
    required this.quantity,
    this.unitPrice,
    required this.status,
    this.notes,
    this.pharmacyResponseNote,
    required this.createdAt,
    required this.updatedAt,
  });

  MedicineReservation copyWith({
    ReservationStatus? status,
    String? pharmacyResponseNote,
    DateTime? updatedAt,
  }) {
    return MedicineReservation(
      id: id,
      customerUserId: customerUserId,
      customerName: customerName,
      pharmacyId: pharmacyId,
      medicineId: medicineId,
      listingId: listingId,
      quantity: quantity,
      unitPrice: unitPrice,
      status: status ?? this.status,
      notes: notes,
      pharmacyResponseNote: pharmacyResponseNote ?? this.pharmacyResponseNote,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
