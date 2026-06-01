import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/driver_order_model.dart';

final driverRepositoryProvider = Provider<DriverRepository>((ref) {
  return DriverRepository(
    FirebaseFirestore.instance,
    FirebaseAuth.instance,
  );
});

final assignedOrdersProvider = StreamProvider<List<DriverOrderModel>>((ref) {
  final repo = ref.watch(driverRepositoryProvider);
  return repo.getAssignedOrders();
});

class DriverRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  DriverRepository(this._firestore, this._auth);

  String? get currentDriverId => _auth.currentUser?.uid;

  /// Fetches orders specifically assigned to this driver
  /// that are ready for delivery or currently on the way.
  Stream<List<DriverOrderModel>> getAssignedOrders() {
    final driverId = currentDriverId;
    if (driverId == null) return Stream.value([]);

    return _firestore
        .collection('orders')
        .where('driverId', isEqualTo: driverId)
        .where('status', whereIn: ['ready', 'on_the_way'])
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => DriverOrderModel.fromJson(doc.data(), doc.id)).toList();
    });
  }

  /// Updates the order status to delivered
  Future<void> markOrderAsDelivered(String orderId) async {
    await _firestore.collection('orders').doc(orderId).update({
      'status': 'delivered',
    });
    
    final driverId = currentDriverId;
    if (driverId != null) {
      await _firestore.collection('users').doc(driverId).update({
        'status': 'available',
      });
    }
  }
}
