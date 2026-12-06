class Review {
  final int id;
  final int repairRequest;
  final String itemName;
  final int mitraId;
  final String mitraName;
  final int rating;
  final String comment;
  final String createdAt;
  final String updatedAt;

  const Review({
    required this.id,
    required this.repairRequest,
    required this.itemName,
    required this.mitraId,
    required this.mitraName,
    required this.rating,
    required this.comment,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Review.fromJson(Map<String, Object?> json) {
    return Review(
      id: json['id'] as int,
      repairRequest: json['repair_request'] as int,
      itemName: json['item_name'] as String,
      mitraId: json['mitra_id'] as int,
      mitraName: json['mitra_name'] as String,
      rating: json['rating'] as int,
      comment: json['comment'] as String,
      createdAt: json['created_at'] as String,
      updatedAt: json['updated_at'] as String,
    );
  }
}