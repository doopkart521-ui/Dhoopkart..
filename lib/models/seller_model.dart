
class SellerModel {
  final String sellerId;
  final String userId;
  final String shopName;
  final String ownerName;
  final String email;
  final String phone;
  final String address;
  final String city;
  final String state;
  final String pincode;
  final String description;
  final String status;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? approvedAt;

  SellerModel({
    required this.sellerId,
    required this.userId,
    required this.shopName,
    required this.ownerName,
    required this.email,
    required this.phone,
    required this.address,
    required this.city,
    required this.state,
    required this.pincode,
    this.description = '',
    this.status = 'pending',
    this.isActive = true,
    DateTime? createdAt,
    this.approvedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'sellerId': sellerId,
      'userId': userId,
      'shopName': shopName,
      'ownerName': ownerName,
      'email': email,
      'phone': phone,
      'address': address,
      'city': city,
      'state': state,
      'pincode': pincode,
      'description': description,
      'status': status,
      'isActive': isActive,
      'createdAt': createdAt,
      'approvedAt': approvedAt,
    };
  }

  factory SellerModel.fromMap(Map<String, dynamic> map) {
    return SellerModel(
      sellerId: map['sellerId']?.toString() ?? '',
      userId: map['userId']?.toString() ?? '',
      shopName: map['shopName']?.toString() ?? '',
      ownerName: map['ownerName']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      address: map['address']?.toString() ?? '',
      city: map['city']?.toString() ?? '',
      state: map['state']?.toString() ?? '',
      pincode: map['pincode']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      status: map['status']?.toString() ?? 'pending',
      isActive: map['isActive'] as bool? ?? true,
      createdAt: _dateFromMap(map['createdAt']),
      approvedAt: map['approvedAt'] == null
          ? null
          : _dateFromMap(map['approvedAt']),
    );
  }

  static DateTime _dateFromMap(dynamic value) {
    if (value is DateTime) return value;

    if (value != null &&
        value.runtimeType.toString() == 'Timestamp') {
      return value.toDate();
    }

    return DateTime.now();
  }

  SellerModel copyWith({
    String? shopName,
    String? phone,
    String? address,
    String? description,
    String? status,
    bool? isActive,
    DateTime? approvedAt,
    bool clearApprovedAt = false,
  }) {
    return SellerModel(
      sellerId: sellerId,
      userId: userId,
      shopName: shopName ?? this.shopName,
      ownerName: ownerName,
      email: email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      city: city,
      state: state,
      pincode: pincode,
      description: description ?? this.description,
      status: status ?? this.status,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      approvedAt:
          clearApprovedAt ? null : (approvedAt ?? this.approvedAt),
    );
  }
}
