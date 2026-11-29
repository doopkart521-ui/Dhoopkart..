
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  // Save new user profile
  Future<void> createUser(UserModel user) async {
    await _users.doc(user.uid).set(user.toMap());
  }

  // Get user profile
  Future<UserModel?> getUser(String uid) async {
    final document = await _users.doc(uid).get();

    if (!document.exists || document.data() == null) {
      return null;
    }

    return UserModel.fromMap({
      ...document.data()!,
      'uid': document.id,
      'createdAt': _readDate(document.data()!['createdAt']),
    });
  }

  // Get live user profile updates
  Stream<UserModel?> streamUser(String uid) {
    return _users.doc(uid).snapshots().map((document) {
      if (!document.exists || document.data() == null) {
        return null;
      }

      final data = document.data()!;

      return UserModel.fromMap({
        ...data,
        'uid': document.id,
        'createdAt': _readDate(data['createdAt']),
      });
    });
  }

  // Update user profile
  Future<void> updateUser({
    required String uid,
    String? name,
    String? phone,
    String? address,
  }) async {
    final Map<String, dynamic> updates = {};

    if (name != null) updates['name'] = name;
    if (phone != null) updates['phone'] = phone;
    if (address != null) updates['address'] = address;

    if (updates.isNotEmpty) {
      await _users.doc(uid).update(updates);
    }
  }

  // Convert Firestore Timestamp into DateTime
  DateTime _readDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return DateTime.now();
  }
}
