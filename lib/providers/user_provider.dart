import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_model.dart';
import '../services/firestore_service.dart';

final userStreamProvider = StreamProvider<UserModel?>((ref) {
  final firestore = ref.watch(firestoreServiceProvider);

  return FirebaseAuth.instance.authStateChanges().asyncExpand((User? user) {
    if (user == null) {
      return Stream<UserModel?>.value(null);
    }
    return firestore.streamUser(user.uid);
  });
});