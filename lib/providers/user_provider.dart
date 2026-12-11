import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_model.dart';
import '../services/firestore_service.dart';

final userStreamProvider = StreamProvider<UserModel?>((ref) {
  final firestore = ref.watch(firestoreServiceProvider);

  return FirebaseAuth.instance.idTokenChanges().asyncExpand((User? user) {
    if (user == null) {
      return Stream<UserModel?>.value(null);
    }
    return _streamUserWithTokenRetry(firestore, user);
  });
});

Stream<UserModel?> _streamUserWithTokenRetry(
  FirestoreService firestore,
  User user,
) async* {
  try {
    await user.getIdToken();
  } catch (_) {}

  var retried = false;
  while (true) {
    try {
      await for (final profile in firestore.streamUser(user.uid)) {
        yield profile;
      }
      break;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' && !retried) {
        retried = true;
        try {
          await user.getIdToken(true);
        } catch (_) {}
        await Future<void>.delayed(const Duration(milliseconds: 400));
        continue;
      }
      rethrow;
    }
  }
}