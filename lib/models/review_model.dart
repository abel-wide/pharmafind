class PharmacyReview {
  final String id;
  final String pharmacyId;
  final String userId;
  final String userName;
  final int rating; // 1 to 5
  final String comment;
  final DateTime createdAt;

  const PharmacyReview({
    required this.id,
    required this.pharmacyId,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });
}
