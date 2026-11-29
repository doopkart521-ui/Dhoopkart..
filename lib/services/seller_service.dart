
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/seller_model.dart';

class SellerService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _sellers =>
      _firestore.collection('sellers');

  // Register a new seller application
  Future<void> registerSeller(SellerModel seller) async {
    await _sellers.doc(seller.userId).set(seller.toMap());
  }

  // Get seller details
  Future<SellerModel?> getSeller(String userId) async {
    final doc = await _sellers.doc(userId).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return SellerModel.fromMap({
      ...doc.data()!,
      'sellerId': doc.id,
      'createdAt': _readDate(doc.data()!['createdAt']),
      'approvedAt': _readNullableDate(doc.data()!['approvedAt']),
    });
  }

  // Get live seller details
  Stream<SellerModel?> streamSeller(String userId) {
    return _sellers.doc(userId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) {
        return null;
      }

      final data = doc.data()!;

      return SellerModel.fromMap({
        ...data,
        'sellerId': doc.id,
        'createdAt': _readDate(data['createdAt']),
        'approvedAt': _readNullableDate(data['approvedAt']),
      });
    });
  }

  // Get all pending seller applications
  Stream<List<SellerModel>> getPendingSellers() {
    return _sellers
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();

        return SellerModel.fromMap({
          ...data,
          'sellerId': doc.id,
          'createdAt': _readDate(data['createdAt']),
          'approvedAt': _readNullableDate(data['approvedAt']),
        });
      }).toList();
    });
  }

  // Get all approved sellers
  Stream<List<SellerModel>> getApprovedSellers() {
    return _sellers
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();

        return SellerModel.fromMap({
          ...data,
          'sellerId': doc.id,
          'createdAt': _readDate(data['createdAt']),
          'approvedAt': _readNullableDate(data['approvedAt']),
        });
      }).toList();
    });
  }

  // Approve seller application
  Future<void> approveSeller(String userId) async {
    await _sellers.doc(userId).update({
      'status': 'approved',
      'isActive': true,
      'approvedAt': FieldValue.serverTimestamp(),
    });
  }

  // Reject seller application
  Future<void> rejectSeller(String userId) async {
    await _sellers.doc(userId).update({
      'status': 'rejected',
      'isActive': false,
    });
  }

  // Suspend seller
  Future<void> suspendSeller(String userId) async {
    await _sellers.doc(userId).update({
      'status': 'suspended',
      'isActive': false,
    });
  }

  // Reactivate approved seller
  Future<void> reactivateSeller(String userId) async {
    await _sellers.doc(userId).update({
      'status': 'approved',
      'isActive': true,
    });
  }

  // Delete seller application
  Future<void> deleteSeller(String userId) async {
    await _sellers.doc(userId).delete();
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
