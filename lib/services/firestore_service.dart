import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_model.dart';

final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService(FirebaseFirestore.instance);
});

class FirestoreService {
  FirestoreService(this._db);

  final FirebaseFirestore _db;

CollectionReference<Map<String, dynamic>> get _users => _db.collection('users');

  Stream<UserModel?> streamUser(String uid) {
    return _users.doc(uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return UserModel.fromMap(doc.data()!);
    });
  }

  Future<UserModel?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return UserModel.fromMap(doc.data()!);
  }

  Future<void> createUserIfNotExists(UserModel user) async {
    final ref = _users.doc(user.uid);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        ...user.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> updateUser(UserModel user) async {
    await _users.doc(user.uid).set({
      ...user.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateFields(String uid, Map<String, dynamic> fields) async {
    await _users.doc(uid).set({
      ...fields,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> removePhoto(String uid) async {
    await _users.doc(uid).update({
      'photoBase64': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> addComfortFeedback(Map<String, dynamic> payload) async {
    await _db.collection('comfort_feedbacks').add({
      ...payload,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
