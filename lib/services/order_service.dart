
import 'package:cloud_firestore/cloud_firestore.dart';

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

  // Create order with individual Seller statuses.
  Future<String> createOrder(
    OrderModel order, {
    List<String> sellerIds = const [],
  }) async {
    final doc = order.orderId.isEmpty
        ? _orders.doc()
        : _orders.doc(order.orderId);

    final uniqueSellerIds = sellerIds.toSet().toList();

    final sellerStatusesMap = <String, String>{
      for (final id in uniqueSellerIds) id: 'placed',
    };

    await doc.set({
      ...order.toMap(),
      'orderId': doc.id,
      'sellerIds': uniqueSellerIds,
      'sellerOrderStatuses': sellerStatusesMap,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return doc.id;
  }

  // Get single order.
  Future<OrderModel?> getOrder(String orderId) async {
    final doc = await _orders.doc(orderId).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return _orderFromDocument(doc);
  }

  // Customer orders.
  Stream<List<OrderModel>> getCustomerOrders(String userId) {
    return _orders
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(_orderFromDocument).toList(),
        );
  }

  // All orders for Admin.
  Stream<List<OrderModel>> getAllOrders() {
    return _orders.snapshots().map(
          (snapshot) =>
              snapshot.docs.map(_orderFromDocument).toList(),
        );
  }

  // Seller orders.
  Stream<List<OrderModel>> getSellerOrders(String sellerId) {
    return _orders
        .where('sellerIds', arrayContains: sellerId)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(_orderFromDocument).toList(),
        );
  }

  // Get individual Seller order status.
  String getSellerOrderStatus(
    Map<String, dynamic> orderData,
    String sellerId,
  ) {
    final statuses = orderData['sellerOrderStatuses'];

    if (statuses is Map && statuses[sellerId] != null) {
      return statuses[sellerId].toString();
    }

    return 'placed';
  }

  // Stream individual Seller order status.
  Stream<String> streamSellerOrderStatus(
    String orderId,
    String sellerId,
  ) {
    return _orders.doc(orderId).snapshots().map((snapshot) {
      final data = snapshot.data();

      if (data == null) {
        return 'placed';
      }

      return getSellerOrderStatus(data, sellerId);
    });
  }

  // Validate Seller status transition.
  bool _isValidSellerTransition(
    String currentStatus,
    String newStatus,
  ) {
    const allowedTransitions = {
      'placed': ['confirmed', 'cancelled'],
      'confirmed': ['processing', 'cancelled'],
      'processing': ['shipped', 'cancelled'],
      'shipped': ['delivered'],
      'delivered': [],
      'cancelled': [],
    };

    return allowedTransitions[currentStatus]?.contains(newStatus) ??
        false;
  }

  // Update only this Seller's order status.
  Future<void> updateSellerOrderStatus({
    required String orderId,
    required String sellerId,
    required String status,
  }) async {
    if (!sellerStatuses.contains(status) || status == 'placed') {
      throw ArgumentError('Invalid seller order status.');
    }

    final docRef = _orders.doc(orderId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);

      if (!snapshot.exists) {
        throw Exception('Order not found.');
      }

      final data = snapshot.data()!;

      final sellerIds = List<String>.from(
        data['sellerIds'] ?? [],
      );

      if (!sellerIds.contains(sellerId)) {
        throw Exception(
          'This order does not belong to your shop.',
        );
      }

      final rawStatuses = data['sellerOrderStatuses'];

      final statuses = rawStatuses is Map
          ? Map<String, dynamic>.from(rawStatuses)
          : <String, dynamic>{};

      final currentStatus =
          statuses[sellerId]?.toString() ?? 'placed';

      if (!_isValidSellerTransition(currentStatus, status)) {
        throw Exception(
          'Invalid status change: $currentStatus to $status',
        );
      }

      statuses[sellerId] = status;

      transaction.update(docRef, {
        'sellerOrderStatuses': statuses,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Existing general/Admin order status.
  Future<void> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    const allowedStatuses = {
      'placed',
      'confirmed',
      'processing',
      'shipped',
      'delivered',
      'cancelled',
    };

    if (!allowedStatuses.contains(status)) {
      throw ArgumentError('Invalid order status.');
    }

    await _orders.doc(orderId).update({
      'orderStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update payment status.
  Future<void> updatePaymentStatus({
    required String orderId,
    required String status,
  }) async {
    const allowedStatuses = {
      'pending',
      'paid',
      'failed',
      'refunded',
    };

    if (!allowedStatuses.contains(status)) {
      throw ArgumentError('Invalid payment status.');
    }

    await _orders.doc(orderId).update({
      'paymentStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Cancel customer order.
  Future<void> cancelOrder(String orderId) async {
    final doc = await _orders.doc(orderId).get();

    if (!doc.exists) {
      throw Exception('Order not found.');
    }

    final status = doc.data()?['orderStatus'];

    if (status == 'shipped' ||
        status == 'delivered' ||
        status == 'cancelled') {
      throw Exception('This order cannot be cancelled.');
    }

    await _orders.doc(orderId).update({
      'orderStatus': 'cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Convert Firestore document to OrderModel.
  OrderModel _orderFromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    if (data == null) {
      throw StateError(
        'Order document has no data: ${doc.id}',
      );
    }

    return OrderModel.fromMap({
      ...data,
      'orderId': doc.id,
      'createdAt': _readDate(data['createdAt']),
      'updatedAt': _readNullableDate(data['updatedAt']),
    });
  }

  DateTime _readDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return DateTime.now();
  }

  DateTime? _readNullableDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }
}
