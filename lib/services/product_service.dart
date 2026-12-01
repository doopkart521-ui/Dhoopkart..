
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/product_model.dart';

class ProductService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _products =>
      _firestore.collection('products');

  // Add new product
  Future<void> addProduct(ProductModel product) async {
    final doc = product.productId.isEmpty
        ? _products.doc()
        : _products.doc(product.productId);

    await doc.set({
      ...product.toMap(),
      'productId': doc.id,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Get single product
  Future<ProductModel?> getProduct(String productId) async {
    final doc = await _products.doc(productId).get();

    if (!doc.exists || doc.data() == null) return null;

    final data = doc.data()!;

    return ProductModel.fromMap({
      ...data,
      'productId': doc.id,
      'createdAt': _readDate(data['createdAt']),
    });
  }

  // Stream all approved and active products
  Stream<List<ProductModel>> getApprovedProducts() {
    return _products
        .where('status', isEqualTo: 'approved')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(_mapProducts);
  }

  // Get products by category
  Stream<List<ProductModel>> getProductsByCategory(String category) {
    return _products
        .where('category', isEqualTo: category)
        .where('status', isEqualTo: 'approved')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(_mapProducts);
  }

  // Search approved products
  Future<List<ProductModel>> searchProducts(String query) async {
    final search = query.trim().toLowerCase();

    if (search.isEmpty) return [];

    final snapshot = await _products
        .where('status', isEqualTo: 'approved')
        .where('isActive', isEqualTo: true)
        .get();

    return _mapProducts(snapshot)
        .where((product) =>
            product.name.toLowerCase().contains(search) ||
            product.category.toLowerCase().contains(search))
        .toList();
  }

  // Get products uploaded by a seller
  Stream<List<ProductModel>> getSellerProducts(String sellerId) {
    return _products
        .where('sellerId', isEqualTo: sellerId)
        .snapshots()
        .map(_mapProducts);
  }

  // Update product details (existing method)
  Future<void> updateProduct(
    String productId,
    Map<String, dynamic> updates,
  ) async {
    const protectedFields = {
      'productId',
      'sellerId',
      'status',
      'createdAt',
    };

    for (final field in updates.keys) {
      if (protectedFields.contains(field)) {
        throw ArgumentError('Cannot update protected field: $field');
      }
    }

    await _products.doc(productId).update(updates);
  }

  // Seller: safely update own product price, stock and active status
  Future<void> updateSellerProduct({
    required String productId,
    required String sellerId,
    double? price,
    int? stock,
    bool? isActive,
  }) async {
    if (price == null && stock == null && isActive == null) {
      throw ArgumentError('No changes provided.');
    }

    if (price != null && price < 0) {
      throw ArgumentError('Price cannot be negative.');
    }

    if (stock != null && stock < 0) {
      throw ArgumentError('Stock cannot be negative.');
    }

    final docRef = _products.doc(productId);
    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      throw Exception('Product not found.');
    }

    final data = snapshot.data();

    if (data == null || data['sellerId'] != sellerId) {
      throw Exception('You cannot update this product.');
    }

    final updates = <String, dynamic>{};

    if (price != null) updates['price'] = price;
    if (stock != null) updates['stock'] = stock;
    if (isActive != null) updates['isActive'] = isActive;

    await docRef.update(updates);
  }

  // Admin: approve product
  Future<void> approveProduct(String productId) async {
    await _products.doc(productId).update({
      'status': 'approved',
      'isActive': true,
    });
  }

  // Admin: reject product
  Future<void> rejectProduct(String productId) async {
    await _products.doc(productId).update({
      'status': 'rejected',
      'isActive': false,
    });
  }

  // Deactivate product
  Future<void> deactivateProduct(String productId) async {
    await _products.doc(productId).update({
      'isActive': false,
    });
  }

  // Delete product
  Future<void> deleteProduct(String productId) async {
    await _products.doc(productId).delete();
  }

  List<ProductModel> _mapProducts(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return snapshot.docs.map((doc) {
      final data = doc.data();

      return ProductModel.fromMap({
        ...data,
        'productId': doc.id,
        'createdAt': _readDate(data['createdAt']),
      });
    }).toList();
  }

  DateTime _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }
}
