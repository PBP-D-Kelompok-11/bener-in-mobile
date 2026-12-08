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

/// Public reviews have a different JSON contract from the customer's CRUD API.
class MitraReview {
  const MitraReview({
    required this.id,
    required this.customerName,
    required this.itemName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory MitraReview.fromJson(Map<String, Object?> json) => MitraReview(
    id: json['id'] as int,
    customerName: json['customer_name'] as String,
    itemName: json['item_name'] as String,
    rating: json['rating'] as int,
    comment: json['comment'] as String,
    createdAt: json['created_at'] as String,
  );

  final int id, rating;
  final String customerName, itemName, comment, createdAt;
}

class MitraReviewSummary {
  const MitraReviewSummary({
    required this.mitraId,
    required this.mitraName,
    required this.averageRating,
    required this.totalReviews,
    required this.reviews,
  });

  factory MitraReviewSummary.fromJson(Map<String, Object?> json) =>
      MitraReviewSummary(
        mitraId: json['mitra_id'] as int,
        mitraName: json['mitra_name'] as String,
        averageRating: (json['average_rating'] as num?)?.toDouble(),
        totalReviews: json['total_reviews'] as int,
        reviews: (json['results'] as List)
            .map((row) => MitraReview.fromJson(row as Map<String, Object?>))
            .toList(),
      );

  final int mitraId, totalReviews;
  final String mitraName;
  final double? averageRating;
  final List<MitraReview> reviews;
}
