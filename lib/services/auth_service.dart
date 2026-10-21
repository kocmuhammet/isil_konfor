import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/user_model.dart';
import '../utils/error_messages.dart';
import 'firestore_service.dart';

// Riverpod üzerinden servise heryerden erişebilmek için Provider oluşturuyoruz
final authServiceProvider = Provider<AuthService>((ref) {
  final firestoreService = ref.read(firestoreServiceProvider);
  return AuthService(FirebaseAuth.instance, firestoreService);
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

/// Tüm metotlar başarıda "Başarılı", hatada KULLANICIYA GÖSTERİLECEK TÜRKÇE
/// mesaj döndürür (Firebase'in İngilizce mesajları ekrana yansımaz).
class AuthService {
  final FirebaseAuth _auth;
  final FirestoreService _firestoreService;

  AuthService(this._auth, this._firestoreService);

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // 1. E-posta ve şifre ile kayıt
  Future<String> signUp({required String email, required String password}) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      if (cred.user != null) {
        final newUser = UserModel(uid: cred.user!.uid, email: cred.user!.email ?? email);
        await _firestoreService.createUserIfNotExists(newUser);
      }
      return 'Başarılı';
    } on FirebaseAuthException catch (e) {
      return authErrorMessage(e);
    } catch (e) {
      return friendlyError(e);
    }
  }

  // 2. E-posta ve şifre ile giriş
  Future<String> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return 'Başarılı';
    } on FirebaseAuthException catch (e) {
      return authErrorMessage(e);
    } catch (e) {
      return friendlyError(e);
    }
  }

  // 3. Çıkış
  Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {
      // Google ile giriş yapılmamışsa sorun değil.
    }
    await _auth.signOut();
  }

  // 4. Şifre sıfırlama
  Future<String> resetPassword({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return 'Başarılı';
    } on FirebaseAuthException catch (e) {
      return authErrorMessage(e);
    } catch (e) {
      return friendlyError(e);
    }
  }

  // 5. Google ile giriş
  Future<String> signInWithGoogle() async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn();
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) return 'İptal edildi';

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final cred = await _auth.signInWithCredential(credential);

      // Google ile ilk kez giriyorsa Firestore'da profilini oluştur
      if (cred.user != null) {
        final newUser = UserModel(
          uid: cred.user!.uid,
          email: cred.user!.email ?? '',
          name: cred.user!.displayName,
        );
        await _firestoreService.createUserIfNotExists(newUser);
      }
      return 'Başarılı';
    } on FirebaseAuthException catch (e) {
      return authErrorMessage(e);
    } catch (e) {
      return friendlyError(e);
    }
  }

  // 6. Telefon numarasına SMS gönderme
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required Function(String verificationId) codeSent,
    required Function(String error) failed,
  }) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            final cred = await _auth.signInWithCredential(credential);
            if (cred.user != null) {
              final newUser = UserModel(uid: cred.user!.uid, email: cred.user!.phoneNumber ?? '');
              await _firestoreService.createUserIfNotExists(newUser);
            }
          } catch (_) {}
        },
        verificationFailed: (FirebaseAuthException e) => failed(authErrorMessage(e)),
        codeSent: (String verificationId, int? resendToken) => codeSent(verificationId),
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
    } catch (e) {
      failed(friendlyError(e));
    }
  }

  // 7. Gelen SMS kodunu doğrulayıp giriş
  Future<String> signInWithSmsCode({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      final PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      final cred = await _auth.signInWithCredential(credential);
      if (cred.user != null) {
        final newUser = UserModel(uid: cred.user!.uid, email: cred.user!.phoneNumber ?? '');
        await _firestoreService.createUserIfNotExists(newUser);
      }
      return 'Başarılı';
    } on FirebaseAuthException catch (e) {
      return authErrorMessage(e);
    } catch (e) {
      return friendlyError(e);
    }
  }
}
