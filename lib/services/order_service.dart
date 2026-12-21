
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/order_model.dart';

class OrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');

  static const List<String> sellerStatuses = [
    'placed',
    'confirmed',
    'processing',
    'shipped',
    'delivered',
    'cancelled',
  ];

  static const List<String> adminStatuses = [
    'placed',
    'confirmed',
    'processing',
    'shipped',
    'delivered',
    'cancelled',
  ];

  /// Creates customer order, seller-specific orders,
  /// and reduces stock in one Firestore transaction.
  Future<String> createOrder(
    OrderModel order, {
    List<String> sellerIds = const [],
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.uid != order.userId) {
      throw Exception('Please sign in again before placing the order.');
    }

    if (order.orderId.trim().isEmpty) {
      throw ArgumentError('A stable order ID is required.');
    }

    if (order.items.isEmpty) {
      throw ArgumentError('Order has no items.');
    }

    final orderRef = _orders.doc(order.orderId);

    final itemsBySeller = <String, List<Map<String, dynamic>>>{};
    final quantitiesByProduct = <String, int>{};

    for (final raw in order.items) {
      final item = Map<String, dynamic>.from(raw);

      final productId = item['productId']?.toString() ?? '';
      final sellerId = item['sellerId']?.toString() ?? '';
      final quantity = (item['quantity'] as num?)?.toInt() ?? 0;

      if (productId.isEmpty || sellerId.isEmpty || quantity <= 0) {
        throw Exception('Invalid product information in cart.');
      }

      itemsBySeller.putIfAbsent(sellerId, () => []).add(item);

      quantitiesByProduct.update(
        productId,
        (value) => value + quantity,
        ifAbsent: () => quantity,
      );
    }

    final derivedSellerIds = itemsBySeller.keys.toSet();

    if (sellerIds.isNotEmpty &&
        !derivedSellerIds.containsAll(sellerIds.toSet())) {
      throw Exception('Seller information does not match order items.');
    }

    final productRefs = quantitiesByProduct.keys
        .map((id) => _firestore.collection('products').doc(id))
        .toList();

    return _firestore.runTransaction<String>((transaction) async {
      // Prevent duplicate stock deduction on retry.
      final existingOrder = await transaction.get(orderRef);

      if (existingOrder.exists) {
        final existingData =
            existingOrder.data() ?? <String, dynamic>{};

        final existingUser = existingData['userId']?.toString();
        final existingQuantities = existingData['productQuantities'];

        var sameCart = existingQuantities is Map &&
            existingQuantities.length == quantitiesByProduct.length;

        if (sameCart) {
          for (final entry in quantitiesByProduct.entries) {
            if (existingQuantities[entry.key] != entry.value) {
              sameCart = false;
              break;
            }
          }
        }

        if (existingUser == user.uid && sameCart) {
          return orderRef.id;
        }

        throw Exception(
          'A previous order attempt exists with different cart details. '
          'Open My Orders before trying again.',
        );
      }

      // Read all products before writing anything.
      final productSnapshots =
          <DocumentSnapshot<Map<String, dynamic>>>[];

      for (final ref in productRefs) {
        productSnapshots.add(await transaction.get(ref));
      }

      final productData = <String, Map<String, dynamic>>{};

      for (final snap in productSnapshots) {
        final data = snap.data();

        if (!snap.exists || data == null) {
          throw Exception('A product in your cart is no longer available.');
        }

        productData[snap.id] = data;
      }

      // Check availability and stock.
      for (final entry in quantitiesByProduct.entries) {
        final data = productData[entry.key]!;

        if (data['status'] != 'approved' ||
            data['isActive'] != true) {
          throw Exception('A product in your cart is unavailable.');
        }

        final stock = (data['stock'] as num?)?.toInt() ?? 0;

        if (stock < entry.value) {
          throw Exception('Insufficient stock.');
        }
      }

      // Verify current seller and product price.
      for (final item in order.items) {
        final current =
            productData[item['productId'].toString()]!;

        final currentSeller =
            current['sellerId']?.toString() ?? '';

        final currentPrice =
            (current['price'] as num?)?.toDouble() ?? -1;

        final submittedPrice =
            (item['price'] as num?)?.toDouble() ?? -2;

        if (currentSeller != item['sellerId']?.toString() ||
            currentPrice != submittedPrice) {
          throw Exception(
            'A product price or seller changed. Refresh your cart.',
          );
        }
      }

      final now = FieldValue.serverTimestamp();

      final productQuantities =
          Map<String, int>.from(quantitiesByProduct);

      final orderData = <String, dynamic>{
        ...order.toMap(),
        'productQuantities': productQuantities,
        'orderId': orderRef.id,
        'sellerIds': derivedSellerIds.toList(),
        'createdAt': now,
        'updatedAt': now,
        'orderStatus': 'placed',
        'paymentStatus': 'pending',
        'paymentMethod': 'cod',
      };

      transaction.set(orderRef, orderData);

      // Create one private order document for each seller.
      for (final entry in itemsBySeller.entries) {
        final sellerId = entry.key;

        final sellerRef =
            orderRef.collection('sellerOrders').doc(sellerId);

        final sellerTotal = entry.value.fold<double>(
          0,
          (sum, item) {
            final itemTotal =
                (item['totalPrice'] as num?)?.toDouble();

            final price =
                (item['price'] as num?)?.toDouble() ?? 0;

            final quantity =
                (item['quantity'] as num?)?.toInt() ?? 0;

            return sum + (itemTotal ?? price * quantity);
          },
        );

        transaction.set(sellerRef, {
          'orderId': orderRef.id,
          'sellerId': sellerId,
          'userId': order.userId,
          'customerName': order.customerName,
          'customerPhone': order.customerPhone,
          'deliveryAddress': order.deliveryAddress,
          'items': entry.value,
          'sellerTotal': sellerTotal,
          'status': 'placed',
          'createdAt': now,
          'updatedAt': now,
        });
      }

      // Reduce stock in the same transaction.
      for (final entry in quantitiesByProduct.entries) {
        final ref =
            _firestore.collection('products').doc(entry.key);

        final currentStock =
            (productData[entry.key]!['stock'] as num).toInt();

        transaction.update(ref, {
          'stock': currentStock - entry.value,
          'lastStockOrderId': orderRef.id,
          'lastStockQuantity': entry.value,
        });
      }

      return orderRef.id;
    });
  }

  Future<OrderModel?> getOrder(String orderId) async {
    final doc = await _orders.doc(orderId).get();

    if (!doc.exists || doc.data() == null) return null;

    return OrderModel.fromMap({
      ...doc.data()!,
      'orderId': doc.id,
    });
  }

  Stream<List<OrderModel>> getCustomerOrders(String userId) {
    return _orders
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => OrderModel.fromMap({
                  ...doc.data(),
                  'orderId': doc.id,
                }),
              )
              .toList(),
        );
  }

  Stream<List<OrderModel>> getAllOrders() {
    return _orders.snapshots().map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => OrderModel.fromMap({
                  ...doc.data(),
                  'orderId': doc.id,
                }),
              )
              .toList(),
        );
  }

  /// Seller-specific collection-group query.
  Stream<QuerySnapshot<Map<String, dynamic>>> getSellerOrders(
    String sellerId,
  ) {
    return _firestore
        .collectionGroup('sellerOrders')
        .where('sellerId', isEqualTo: sellerId)
        .snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> streamSellerOrder({
    required String orderId,
    required String sellerId,
  }) {
    return _orders
        .doc(orderId)
        .collection('sellerOrders')
        .doc(sellerId)
        .snapshots();
  }

  bool _validTransition(String current, String next) {
    const transitions = {
      'placed': ['confirmed', 'cancelled'],
      'confirmed': ['processing', 'cancelled'],
      'processing': ['shipped', 'cancelled'],
      'shipped': ['delivered'],
      'delivered': <String>[],
      'cancelled': <String>[],
    };

    return transitions[current]?.contains(next) ?? false;
  }

  Future<void> updateSellerOrderStatus({
    required String orderId,
    required String sellerId,
    required String status,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null || uid != sellerId) {
      throw Exception('Not authorized.');
    }

    if (!sellerStatuses.contains(status) || status == 'placed') {
      throw ArgumentError('Invalid seller status.');
    }

    final ref =
        _orders.doc(orderId).collection('sellerOrders').doc(sellerId);

    await _firestore.runTransaction((transaction) async {
      final snap = await transaction.get(ref);

      if (!snap.exists) {
        throw Exception('Seller order not found.');
      }

      final data = snap.data()!;
      final current = data['status']?.toString() ?? 'placed';

      if (!_validTransition(current, status)) {
        throw Exception('Invalid status change: $current → $status');
      }

      transaction.update(ref, {
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    if (!adminStatuses.contains(status)) {
      throw ArgumentError('Invalid order status.');
    }

    await _orders.doc(orderId).update({
      'orderStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updatePaymentStatus({
    required String orderId,
    required String status,
  }) async {
    const allowed = {
      'pending',
      'paid',
      'failed',
      'refunded',
    };

    if (!allowed.contains(status)) {
      throw ArgumentError('Invalid payment status.');
    }

    await _orders.doc(orderId).update({
      'paymentStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
