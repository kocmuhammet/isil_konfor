import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../utils/app_info.dart';

/// KVKK açık rıza kaydını (kanıt için) Firestore'da kullanıcı belgesine yazar.
class ConsentService {
  ConsentService._();

  static Future<void> saveRemote(bool granted) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'consent': {
          'health': granted,
          'version': AppInfo.kvkkVersion,
          'updatedAt': FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true));
    } catch (_) {
      // Çevrimdışıysa yerel karar yine geçerlidir.
    }
  }
}
