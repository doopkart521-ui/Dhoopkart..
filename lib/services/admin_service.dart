
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');

  // Verify that the currently logged-in user is an admin.
  Future<void> _verifyAdmin() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final doc = await _users.doc(user.uid).get();

    if (!doc.exists || doc.data()?['role'] != 'admin') {
      throw Exception('Admin permission required.');
    }
  }

  // Get all registered users.
  Stream<QuerySnapshot<Map<String, dynamic>>> getUsers() {
    return _users
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Get all orders.
  Stream<QuerySnapshot<Map<String, dynamic>>> getOrders() {
    return _orders
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Activate or deactivate a user.
  Future<void> updateUserStatus({
    required String userId,
    required bool isActive,
  }) async {
    await _verifyAdmin();

    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      throw Exception('Please login first.');
    }

    if (currentUser.uid == userId && !isActive) {
      throw Exception('You cannot deactivate your own admin account.');
    }

    final userDoc = await _users.doc(userId).get();

    if (!userDoc.exists) {
      throw Exception('User not found.');
    }

    if (userDoc.data()?['role'] == 'admin' && !isActive) {
      throw Exception('Admin accounts cannot be deactivated here.');
    }

    await _users.doc(userId).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update overall order status.
  Future<void> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    await _verifyAdmin();

    const allowedStatuses = {
      'placed',
      'confirmed',
      'processing',
      'shipped',
      'delivered',
      'cancelled',
    };

    final normalizedStatus = status.toLowerCase().trim();

    if (!allowedStatuses.contains(normalizedStatus)) {
      throw Exception('Invalid order status.');
    }

    final orderDoc = await _orders.doc(orderId).get();

    if (!orderDoc.exists) {
      throw Exception('Order not found.');
    }

    await _orders.doc(orderId).update({
      'orderStatus': normalizedStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update payment status.
  Future<void> updatePaymentStatus({
    required String orderId,
    required String status,
  }) async {
    await _verifyAdmin();

    const allowedStatuses = {
      'pending',
      'paid',
      'failed',
      'refunded',
    };

    final normalizedStatus = status.toLowerCase().trim();

    if (!allowedStatuses.contains(normalizedStatus)) {
      throw Exception('Invalid payment status.');
    }

    final orderDoc = await _orders.doc(orderId).get();

    if (!orderDoc.exists) {
      throw Exception('Order not found.');
    }

    await _orders.doc(orderId).update({
      'paymentStatus': normalizedStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Get one user.
  Future<Map<String, dynamic>?> getUser(String userId) async {
    await _verifyAdmin();

    final doc = await _users.doc(userId).get();

    if (!doc.exists) return null;

    return {
      ...doc.data()!,
      'userId': doc.id,
    };
  }

  // Get one order.
  Future<Map<String, dynamic>?> getOrder(String orderId) async {
    await _verifyAdmin();

    final doc = await _orders.doc(orderId).get();

    if (!doc.exists) return null;

    return {
      ...doc.data()!,
      'orderId': doc.id,
    };
  }
}
