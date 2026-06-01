import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/order_model.dart';
import '../../auth/data/auth_repository.dart';

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepository(FirebaseFirestore.instance);
});

final customerOrdersProvider = StreamProvider<List<OrderModel>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);
  return ref.watch(orderRepositoryProvider).getUserOrdersStream(user.uid);
});

final restaurantOrdersProvider = StreamProvider.family<List<OrderModel>, String>((ref, restaurantId) {
  return ref.watch(orderRepositoryProvider).getRestaurantOrdersStream(restaurantId);
});

class OrderRepository {
  final FirebaseFirestore _firestore;

  OrderRepository(this._firestore);

  Future<void> createOrder(OrderModel order) async {
    await _firestore.collection('orders').doc(order.id).set(order.toJson());
  }

  Future<void> updateOrderStatus(String orderId, OrderStatus status) async {
    await _firestore.collection('orders').doc(orderId).update({
      'status': status.name,
    });
  }

  Future<void> updateCustomerLocation(String orderId, double lat, double lng) async {
    await _firestore.collection('orders').doc(orderId).update({
      'customerLatitude': lat,
      'customerLongitude': lng,
    });
  }

  Stream<List<OrderModel>> getUserOrdersStream(String customerId) {
    return _firestore
        .collection('orders')
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snapshot) {
      final docs = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return OrderModel.fromJson(data);
      }).toList();
      docs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return docs;
    });
  }

  Stream<List<OrderModel>> getRestaurantOrdersStream(String restaurantId) {
    return _firestore
        .collection('orders')
        .where('restaurantId', isEqualTo: restaurantId)
        .snapshots()
        .map((snapshot) {
      final docs = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return OrderModel.fromJson(data);
      }).toList();
      docs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return docs;
    });
  }

  Future<void> submitOrderRating(String orderId, String restaurantId, double rating) async {
    // 1. Update order
    await _firestore.collection('orders').doc(orderId).update({
      'isRated': true,
      'ratingGiven': rating,
    });

    // 2. Update restaurant rating using transaction to ensure correct math
    final restaurantRef = _firestore.collection('restaurants').doc(restaurantId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(restaurantRef);
      if (!snapshot.exists) return;

      final currentRating = (snapshot.data()?['rating'] as num?)?.toDouble() ?? 0.0;
      final currentCount = (snapshot.data()?['ratingCount'] as num?)?.toInt() ?? 0;

      final newCount = currentCount + 1;
      final newRating = ((currentRating * currentCount) + rating) / newCount;

      transaction.update(restaurantRef, {
        'rating': newRating,
        'ratingCount': newCount,
      });
    });
  }
}
