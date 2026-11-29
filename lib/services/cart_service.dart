
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/cart_model.dart';

class CartService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _cartItems(String userId) {
    return _firestore
        .collection('carts')
        .doc(userId)
        .collection('items');
  }

  // Add product to cart
  Future<void> addToCart({
    required String userId,
    required CartModel item,
  }) async {
    final doc = _cartItems(userId).doc(item.productId);
    final existing = await doc.get();

    if (existing.exists) {
      final currentQuantity =
          (existing.data()?['quantity'] as num?)?.toInt() ?? 0;

      await doc.update({
        'quantity': currentQuantity + item.quantity,
      });
    } else {
      await doc.set(item.toMap());
    }
  }

  // Get live cart items
  Stream<List<CartModel>> getCartItems(String userId) {
    return _cartItems(userId).snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => CartModel.fromMap(doc.data()))
          .toList();
    });
  }

  // Update product quantity
  Future<void> updateQuantity({
    required String userId,
    required String productId,
    required int quantity,
  }) async {
    if (quantity <= 0) {
      await removeFromCart(
        userId: userId,
        productId: productId,
      );
      return;
    }

    await _cartItems(userId).doc(productId).update({
      'quantity': quantity,
    });
  }

  // Increase quantity
  Future<void> increaseQuantity({
    required String userId,
    required String productId,
  }) async {
    final doc = _cartItems(userId).doc(productId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(doc);

      if (!snapshot.exists) return;

      final current =
          (snapshot.data()?['quantity'] as num?)?.toInt() ?? 0;

      transaction.update(doc, {'quantity': current + 1});
    });
  }

  // Decrease quantity
  Future<void> decreaseQuantity({
    required String userId,
    required String productId,
  }) async {
    final doc = _cartItems(userId).doc(productId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(doc);

      if (!snapshot.exists) return;

      final current =
          (snapshot.data()?['quantity'] as num?)?.toInt() ?? 1;

      if (current <= 1) {
        transaction.delete(doc);
      } else {
        transaction.update(doc, {'quantity': current - 1});
      }
    });
  }

  // Remove one product from cart
  Future<void> removeFromCart({
    required String userId,
    required String productId,
  }) async {
    await _cartItems(userId).doc(productId).delete();
  }

  // Clear entire cart
  Future<void> clearCart(String userId) async {
    final snapshot = await _cartItems(userId).get();

    final batch = _firestore.batch();

    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  // Calculate cart total
  double calculateTotal(List<CartModel> items) {
    return items.fold(
      0.0,
      (total, item) => total + item.totalPrice,
    );
  }

  // Count total products in cart
  int calculateItemCount(List<CartModel> items) {
    return items.fold(
      0,
      (total, item) => total + item.quantity,
    );
  }
}
