
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Future<void> createUser(UserModel user) async {
    await _users.doc(user.uid).set(user.toMap());
  }

  Future<UserModel?> getUser(String uid) async {
    final document = await _users.doc(uid).get();

    if (!document.exists || document.data() == null) {
      return null;
    }

    return UserModel.fromMap({
      ...document.data()!,
      'uid': document.id,
    });
  }

  Stream<UserModel?> streamUser(String uid) {
    return _users.doc(uid).snapshots().map((document) {
      if (!document.exists || document.data() == null) {
        return null;
      }

      return UserModel.fromMap({
        ...document.data()!,
        'uid': document.id,
      });
    });
  }

  Future<void> updateUser({
    required String uid,
    String? name,
    String? phone,
    String? address,
  }) async {
    final updates = <String, dynamic>{};

    if (name != null) updates['name'] = name;
    if (phone != null) updates['phone'] = phone;
    if (address != null) updates['address'] = address;

    if (updates.isNotEmpty) {
      await _users.doc(uid).update(updates);
    }
  }
}
