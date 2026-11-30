
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/order_model.dart';

class OrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');

  // Create a new order
  Future<String> createOrder(OrderModel order) async {
    final doc = order.orderId.isEmpty
        ? _orders.doc()
        : _orders.doc(order.orderId);

    await doc.set({
      ...order.toMap(),
      'orderId': doc.id,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return doc.id;
  }

  // Get a single order
  Future<OrderModel?> getOrder(String orderId) async {
    final doc = await _orders.doc(orderId).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return _orderFromDocument(doc);
  }

  // Get live orders for a customer
  Stream<List<OrderModel>> getCustomerOrders(String userId) {
    return _orders
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map(_orderFromDocument).toList();
    });
  }

  // Get all orders (Admin use only)
  Stream<List<OrderModel>> getAllOrders() {
    return _orders.snapshots().map((snapshot) {
      return snapshot.docs.map(_orderFromDocument).toList();
    });
  }

  // Get orders containing a seller's products
  Stream<List<OrderModel>> getSellerOrders(String sellerId) {
    return _orders
        .where('sellerIds', arrayContains: sellerId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map(_orderFromDocument).toList();
    });
  }

  // Update order status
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
      throw ArgumentError('Invalid order status');
    }

    await _orders.doc(orderId).update({
      'orderStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update payment status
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
      throw ArgumentError('Invalid payment status');
    }

    await _orders.doc(orderId).update({
      'paymentStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Cancel an order
  Future<void> cancelOrder(String orderId) async {
    final doc = await _orders.doc(orderId).get();

    if (!doc.exists) {
      throw Exception('Order not found');
    }

    final status = doc.data()?['orderStatus'];

    if (status == 'shipped' ||
        status == 'delivered' ||
        status == 'cancelled') {
      throw Exception('This order cannot be cancelled');
    }

    await _orders.doc(orderId).update({
      'orderStatus': 'cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Convert Firestore document into OrderModel
  OrderModel _orderFromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    if (data == null) {
      throw StateError('Order document has no data: ${doc.id}');
    }

    return _parseOrder(doc.id, data);
  }

  // Parse order data
  OrderModel _parseOrder(
    String id,
    Map<String, dynamic> data,
  ) {
    return OrderModel.fromMap({
      ...data,
      'orderId': id,
      'createdAt': _readDate(data['createdAt']),
      'updatedAt': _readNullableDate(data['updatedAt']),
    });
  }

  DateTime _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  DateTime? _readNullableDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
