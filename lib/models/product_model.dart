
class ProductModel {
  final String productId;
  final String sellerId;
  final String name;
  final String description;
  final String category;
  final double price;
  final double? originalPrice;
  final String imageUrl;
  final List<String> images;
  final int stock;
  final String status;
  final bool isActive;
  final DateTime createdAt;

  ProductModel({
    required this.productId,
    required this.sellerId,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    this.originalPrice,
    this.imageUrl = '',
    this.images = const [],
    required this.stock,
    this.status = 'pending',
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'sellerId': sellerId,
      'name': name,
      'description': description,
      'category': category,
      'price': price,
      'originalPrice': originalPrice,
      'imageUrl': imageUrl,
      'images': images,
      'stock': stock,
      'status': status,
      'isActive': isActive,
      'createdAt': createdAt,
    };
  }

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      productId: map['productId']?.toString() ?? '',
      sellerId: map['sellerId']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      category: map['category']?.toString() ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      originalPrice: (map['originalPrice'] as num?)?.toDouble(),
      imageUrl: map['imageUrl']?.toString() ?? '',
      images: List<String>.from(map['images'] ?? const []),
      stock: (map['stock'] as num?)?.toInt() ?? 0,
      status: map['status']?.toString() ?? 'pending',
      isActive: map['isActive'] as bool? ?? true,
      createdAt: _readDate(map['createdAt']),
    );
  }

  static DateTime _readDate(dynamic value) {
    if (value is DateTime) return value;

    // Firestore Timestamp support
    if (value != null && value.runtimeType.toString() == 'Timestamp') {
      return value.toDate();
    }

    return DateTime.now();
  }

  ProductModel copyWith({
    String? name,
    String? description,
    String? category,
    double? price,
    double? originalPrice,
    String? imageUrl,
    List<String>? images,
    int? stock,
    String? status,
    bool? isActive,
  }) {
    return ProductModel(
      productId: productId,
      sellerId: sellerId,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      price: price ?? this.price,
      originalPrice: originalPrice ?? this.originalPrice,
      imageUrl: imageUrl ?? this.imageUrl,
      images: images ?? this.images,
      stock: stock ?? this.stock,
      status: status ?? this.status,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }
}
