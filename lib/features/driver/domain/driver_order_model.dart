import 'package:cloud_firestore/cloud_firestore.dart';

enum DriverOrderStatus { pending, accepted, preparing, ready, on_the_way, delivered, cancelled }
class DriverOrderModel {
  final String id;
  final String customerId;
  final String restaurantId;
  final String driverId;
  final double totalPrice;
  final DriverOrderStatus status;
  final DateTime createdAt;
  final double customerLatitude;
  final double customerLongitude;

  DriverOrderModel({
    required this.id,
    required this.customerId,
    required this.restaurantId,
    required this.driverId,
    required this.totalPrice,
    required this.status,
    required this.createdAt,
    this.customerLatitude = 0.0,
    this.customerLongitude = 0.0,
  });

  factory DriverOrderModel.fromJson(Map<String, dynamic> json, String docId) {
    return DriverOrderModel(
      id: docId,
      customerId: json['customerId'] as String? ?? '',
      restaurantId: json['restaurantId'] as String? ?? '',
      driverId: json['driverId'] as String? ?? '',
      totalPrice: (json['totalPrice'] as num?)?.toDouble() ?? 0.0,
      status: DriverOrderStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => DriverOrderStatus.pending,
      ),
      createdAt: json['createdAt'] != null
          ? (json['createdAt'] is Timestamp 
              ? (json['createdAt'] as Timestamp).toDate() 
              : DateTime.parse(json['createdAt'].toString()))
          : DateTime.now(),
      customerLatitude: (json['customerLatitude'] as num?)?.toDouble() ?? 0.0,
      customerLongitude: (json['customerLongitude'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
