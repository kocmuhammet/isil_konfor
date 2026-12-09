import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';
import 'firestore_service.dart';

// Auth servisine Firestore servisini de veriyoruz ki aynı anda çalışabilsinler
final authServiceProvider = Provider<AuthService>((ref) {
  final firestoreService = ref.read(firestoreServiceProvider);
  return AuthService(FirebaseAuth.instance, firestoreService);
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

class AuthService {
  final FirebaseAuth _auth;
  final FirestoreService _firestoreService; // Firestore entegrasyonu

  AuthService(this._auth, this._firestoreService);

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // 1. E-Posta & Şifre ile Kayıt Olma
  Future<String> signUp({required String email, required String password}) async {
    try {
      UserCredential cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      
      // Kayıt başarılıysa Firestore'a da kullanıcı profilini aç
      if (cred.user != null) {
        UserModel newUser = UserModel(uid: cred.user!.uid, email: cred.user!.email ?? email);
        await _firestoreService.createUserIfNotExists(newUser);
      }
      return "Başarılı";
    } on FirebaseAuthException catch (e) {
      return e.message ?? "Kayıt sırasında bir hata oluştu";
    }
  }

  // 2. E-Posta & Şifre ile Giriş Yapma (Giriş yaparken ekstra kayıt yapmaya gerek yok)
  Future<String> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return "Başarılı";
    } on FirebaseAuthException catch (e) {
      return e.message ?? "Giriş sırasında bir hata oluştu";
    }
  }

  // 3. Çıkış Yapma
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // 4. Şifre Sıfırlama
  Future<String> resetPassword({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return "Başarılı";
    } on FirebaseAuthException catch (e) {
      return e.message ?? "Şifre sıfırlama e-postası gönderilemedi.";
    }
  }

  // 5. Google ile Giriş Yapma
  Future<String> signInWithGoogle() async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn();
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) return "İptal edildi"; 

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential cred = await _auth.signInWithCredential(credential);
      
      // Google ile ilk kez giriyorsa Firestore'da profilini oluştur
      if (cred.user != null) {
        UserModel newUser = UserModel(
          uid: cred.user!.uid, 
          email: cred.user!.email ?? '',
          name: cred.user!.displayName, // Google'daki ismini de çekiyoruz
        );
        await _firestoreService.createUserIfNotExists(newUser);
      }

      return "Başarılı";
    } on FirebaseAuthException catch (e) {
      return e.message ?? "Google ile giriş yapılırken bir hata oluştu.";
    } catch (e) {
      return "Beklenmeyen bir hata: $e";
    }
  }

  // 6. Telefon Numarasına SMS Gönderme (Aynı kalıyor)
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required Function(String verificationId) codeSent,
    required Function(String error) failed,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber, 
      verificationCompleted: (PhoneAuthCredential credential) async {
        UserCredential cred = await _auth.signInWithCredential(credential);
        if (cred.user != null) {
          UserModel newUser = UserModel(uid: cred.user!.uid, email: cred.user!.phoneNumber ?? '');
          await _firestoreService.createUserIfNotExists(newUser);
        }
      },
      verificationFailed: (FirebaseAuthException e) => failed(e.message ?? 'Doğrulama başarısız oldu.'),
      codeSent: (String verificationId, int? resendToken) => codeSent(verificationId),
      codeAutoRetrievalTimeout: (String verificationId) {},
    );
  }

  // 7. Gelen SMS Kodunu Doğrulayıp Giriş Yapma
  Future<String> signInWithSmsCode({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      UserCredential cred = await _auth.signInWithCredential(credential);
      
      if (cred.user != null) {
        UserModel newUser = UserModel(uid: cred.user!.uid, email: cred.user!.phoneNumber ?? '');
        await _firestoreService.createUserIfNotExists(newUser);
      }
      return "Başarılı";
    } on FirebaseAuthException catch (e) {
      return e.message ?? "Kod hatalı veya süresi dolmuş.";
    } catch (e) {
      return "Beklenmeyen hata: $e";
    }
  }
}