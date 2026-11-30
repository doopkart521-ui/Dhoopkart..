
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/seller_model.dart';

class SellerService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _sellers =>
      _firestore.collection('sellers');

  Future<void> registerSeller(SellerModel seller) async {
    await _sellers.doc(seller.userId).set({
      ...seller.toMap(),
      'sellerId': seller.userId,
      'userId': seller.userId,
      'status': 'pending',
      'isActive': false,
      'createdAt': FieldValue.serverTimestamp(),
      'approvedAt': null,
    });
  }

  Future<SellerModel?> getSeller(String userId) async {
    final doc = await _sellers.doc(userId).get();

    if (!doc.exists || doc.data() == null) return null;

    return _sellerFromDocument(doc);
  }

  Stream<SellerModel?> streamSeller(String userId) {
    return _sellers.doc(userId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return _sellerFromDocument(doc);
    });
  }

  Stream<List<SellerModel>> getPendingSellers() {
    return _sellers
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map(_sellerFromDocument).toList();
    });
  }

  Stream<List<SellerModel>> getApprovedSellers() {
    return _sellers
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map(_sellerFromDocument).toList();
    });
  }

  Future<void> approveSeller(String userId) async {
    await _sellers.doc(userId).update({
      'status': 'approved',
      'isActive': true,
      'approvedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> rejectSeller(String userId) async {
    await _sellers.doc(userId).update({
      'status': 'rejected',
      'isActive': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> suspendSeller(String userId) async {
    await _sellers.doc(userId).update({
      'status': 'suspended',
      'isActive': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> reactivateSeller(String userId) async {
    await _sellers.doc(userId).update({
      'status': 'approved',
      'isActive': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteSeller(String userId) async {
    await _sellers.doc(userId).delete();
  }

  SellerModel _sellerFromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    if (data == null) {
      throw StateError('Seller document has no data: ${doc.id}');
    }

    return SellerModel.fromMap({
      ...data,
      'sellerId': doc.id,
      'userId': data['userId'] ?? doc.id,
      'createdAt': _readDate(data['createdAt']),
      'approvedAt': _readNullableDate(data['approvedAt']),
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
