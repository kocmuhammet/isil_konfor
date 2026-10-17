import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';

// Riverpod üzerinden Firestore servisine her yerden erişmek için
final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService();
});

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 1. Kullanıcı İlk Kez Kayıt Olduğunda Veritabanında Oluşturma
  Future<void> createUserIfNotExists(UserModel user) async {
    // Önce bu kullanıcının veritabanında olup olmadığına bakıyoruz
    final doc = await _db.collection('users').doc(user.uid).get();
    
    // Eğer yoksa (yeni kayıt), veritabanına ekle
    if (!doc.exists) {
      await _db.collection('users').doc(user.uid).set(user.toMap());
    }
  }

  // 2. Profil Ekranında Göstermek İçin Kullanıcı Verisini Çekme
  Future<UserModel?> getUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return UserModel.fromMap(doc.data()!);
    }
    return null;
  }

  // 3. Kullanıcı Kendi Bilgilerini (Boy, Kilo vb.) Güncellediğinde
  Future<void> updateUser(UserModel user) async {
    // Sadece değişen alanları güncellemek için merge: true kullanıyoruz
    await _db.collection('users').doc(user.uid).set(user.toMap(), SetOptions(merge: true));
  }
}