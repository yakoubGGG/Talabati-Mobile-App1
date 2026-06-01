enum OrderStatus { pending, accepted, preparing, ready, on_the_way, delivered, cancelled }

class OrderModel {
  final String id;
  final String customerId;
  final String restaurantId;
  final List<dynamic> items; 
  final double totalPrice;
  final OrderStatus status;
  final DateTime createdAt;
  final double customerLatitude;
  final double customerLongitude;
  final String notes;
  final bool isRated;
  final double ratingGiven;

  OrderModel({
    required this.id,
    required this.customerId,
    required this.restaurantId,
    required this.items,
    required this.totalPrice,
    required this.status,
    required this.createdAt,
    this.customerLatitude = 0.0,
    this.customerLongitude = 0.0,
    this.notes = '',
    this.isRated = false,
    this.ratingGiven = 0.0,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id'] as String? ?? '',
      customerId: json['customerId'] as String? ?? '',
      restaurantId: json['restaurantId'] as String? ?? '',
      items: json['items'] as List<dynamic>? ?? [],
      totalPrice: (json['totalPrice'] as num?)?.toDouble() ?? 0.0,
      status: OrderStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => OrderStatus.pending,
      ),
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt'] as String) 
          : DateTime.now(),
      customerLatitude: (json['customerLatitude'] as num?)?.toDouble() ?? 0.0,
      customerLongitude: (json['customerLongitude'] as num?)?.toDouble() ?? 0.0,
      notes: json['notes'] as String? ?? '',
      isRated: json['isRated'] as bool? ?? false,
      ratingGiven: (json['ratingGiven'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customerId': customerId,
      'restaurantId': restaurantId,
      'items': items,
      'totalPrice': totalPrice,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'customerLatitude': customerLatitude,
      'customerLongitude': customerLongitude,
      'notes': notes,
      'isRated': isRated,
      'ratingGiven': ratingGiven,
    };
  }
  
  OrderModel copyWith({
    String? id,
    String? customerId,
    String? restaurantId,
    List<dynamic>? items,
    double? totalPrice,
    OrderStatus? status,
    DateTime? createdAt,
    double? customerLatitude,
    double? customerLongitude,
    String? notes,
    bool? isRated,
    double? ratingGiven,
  }) {
    return OrderModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      restaurantId: restaurantId ?? this.restaurantId,
      items: items ?? this.items,
      totalPrice: totalPrice ?? this.totalPrice,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      customerLatitude: customerLatitude ?? this.customerLatitude,
      customerLongitude: customerLongitude ?? this.customerLongitude,
      notes: notes ?? this.notes,
      isRated: isRated ?? this.isRated,
      ratingGiven: ratingGiven ?? this.ratingGiven,
    );
  }
}
