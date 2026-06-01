import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/restaurant_model.dart';
import '../domain/menu_item_model.dart';

final restaurantRepositoryProvider = Provider<RestaurantRepository>((ref) {
  return RestaurantRepository(FirebaseFirestore.instance);
});

final restaurantsProvider = StreamProvider<List<RestaurantModel>>((ref) {
  return ref.watch(restaurantRepositoryProvider).getRestaurants();
});

final allOffersProvider = StreamProvider<List<MenuItemModel>>((ref) {
  return ref.watch(restaurantRepositoryProvider).getAllMenuItems();
});

class RestaurantRepository {
  final FirebaseFirestore _firestore;

  RestaurantRepository(this._firestore);

  Stream<List<RestaurantModel>> getRestaurants() {
    return _firestore.collection('restaurants').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => RestaurantModel.fromJson(doc.data())).toList();
    });
  }

  Future<RestaurantModel?> getRestaurantById(String id) async {
    final doc = await _firestore.collection('restaurants').doc(id).get();
    if (doc.exists && doc.data() != null) {
      return RestaurantModel.fromJson(doc.data()!);
    }
    return null;
  }

  Future<void> createOrUpdateRestaurant(RestaurantModel restaurant) async {
    await _firestore
        .collection('restaurants')
        .doc(restaurant.id)
        .set(restaurant.toJson(), SetOptions(merge: true));
  }

  Stream<List<MenuItemModel>> getMenuItems(String restaurantId) {
    return _firestore
        .collection('restaurants')
        .doc(restaurantId)
        .collection('menuItems')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => MenuItemModel.fromJson(doc.data())).toList();
    });
  }

  Future<void> addMenuItem(MenuItemModel item) async {
    await _firestore
        .collection('restaurants')
        .doc(item.restaurantId)
        .collection('menuItems')
        .doc(item.id)
        .set(item.toJson());
  }

  Stream<List<MenuItemModel>> getAllMenuItems() {
    return _firestore.collectionGroup('menuItems').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => MenuItemModel.fromJson(doc.data())).toList();
    });
  }
}
