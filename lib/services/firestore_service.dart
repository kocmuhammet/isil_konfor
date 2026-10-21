import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_model.dart';

final firestoreServiceProvider = Provider<FirestoreService>((ref) => FirestoreService());

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 1. Kullanıcı ilk kez kayıt olduğunda veritabanında oluşturma
  Future<void> createUserIfNotExists(UserModel user) async {
    final doc = await _db.collection('users').doc(user.uid).get();
    if (!doc.exists) {
      await _db.collection('users').doc(user.uid).set(user.toMap(forCreate: true));
    }
  }

  // 2. Kullanıcı verisini çekme
  Future<UserModel?> getUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return UserModel.fromMap(doc.data()!);
    }
    return null;
  }

  // 3. Profil bilgilerini (boy, kilo vb.) güncelleme
  Future<void> updateUser(UserModel user) async {
    await _db.collection('users').doc(user.uid).set(user.toMap(), SetOptions(merge: true));
  }

  // 4. Tek tek alan güncelleme (ad, fotoğraf vb.)
  Future<void> updateFields(String uid, Map<String, dynamic> fields) async {
    await _db.collection('users').doc(uid).set(fields, SetOptions(merge: true));
  }

  // 5. Profil fotoğrafını kaldırma
  Future<void> removePhoto(String uid) async {
    await _db.collection('users').doc(uid).update({'photoBase64': FieldValue.delete()});
  }
}
