class RestaurantModel {
  final String id;
  final String ownerId;
  final String name;
  final String description;
  final String imageUrl;
  final double rating;
  final int ratingCount;
  final double latitude;
  final double longitude;

  RestaurantModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.rating,
    this.ratingCount = 0,
    required this.latitude,
    required this.longitude,
  });

  factory RestaurantModel.fromJson(Map<String, dynamic> json) {
    return RestaurantModel(
      id: json['id'] as String,
      ownerId: json['ownerId'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      imageUrl: json['imageUrl'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      ratingCount: json['ratingCount'] as int? ?? 0,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ownerId': ownerId,
      'name': name,
      'description': description,
      'imageUrl': imageUrl,
      'rating': rating,
      'ratingCount': ratingCount,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}
