import 'dart:async';
import 'dart:io' show SocketException;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart' show PlatformException;

import '../providers/location_provider.dart';

/// Firebase Authentication hata kodlarının Türkçe karşılıkları.
String authErrorMessage(FirebaseException e) {
  switch (e.code) {
    case 'invalid-email':
      return 'E-posta adresi geçersiz.';
    case 'user-disabled':
      return 'Bu hesap devre dışı bırakılmış.';
    case 'user-not-found':
      return 'Bu e-posta ile kayıtlı bir hesap bulunamadı.';
    case 'wrong-password':
      return 'Şifre hatalı.';
    case 'invalid-credential':
    case 'invalid-login-credentials':
      return 'E-posta veya şifre hatalı.';
    case 'email-already-in-use':
      return 'Bu e-posta adresi zaten kullanımda. Giriş yapmayı deneyin.';
    case 'weak-password':
      return 'Şifre çok zayıf. En az 6 karakter kullanın.';
    case 'operation-not-allowed':
      return 'Bu giriş yöntemi şu an etkin değil.';
    case 'too-many-requests':
      return 'Çok fazla deneme yapıldı. Lütfen biraz bekleyip tekrar deneyin.';
    case 'network-request-failed':
      return 'İnternet bağlantısı yok. Bağlantınızı kontrol edin.';
    case 'requires-recent-login':
      return 'Güvenlik için çıkış yapıp yeniden giriş yaptıktan sonra tekrar deneyin.';
    case 'account-exists-with-different-credential':
      return 'Bu e-posta başka bir yöntemle (örn. Google) kayıtlı. O yöntemle giriş yapın.';
    case 'credential-already-in-use':
      return 'Bu kimlik bilgisi başka bir hesapta kullanılıyor.';
    case 'invalid-verification-code':
      return 'SMS kodu hatalı.';
    case 'invalid-verification-id':
      return 'Doğrulama oturumu geçersiz. SMS kodunu yeniden isteyin.';
    case 'session-expired':
      return 'SMS kodunun süresi doldu. Yeni kod isteyin.';
    case 'invalid-phone-number':
      return 'Telefon numarası geçersiz.';
    case 'missing-phone-number':
      return 'Telefon numarasını girin.';
    case 'quota-exceeded':
      return 'SMS gönderim limiti aşıldı. Daha sonra tekrar deneyin.';
    case 'captcha-check-failed':
    case 'app-not-authorized':
    case 'missing-client-identifier':
    case 'missing-app-credential':
      return 'Cihaz doğrulaması başarısız oldu. Uygulamayı kapatıp tekrar deneyin.';
    case 'internal-error':
    case 'unknown':
      return 'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.';
    default:
      return 'Bir hata oluştu (kod: ${e.code}).';
  }
}

/// Herhangi bir hatayı kullanıcıya gösterilecek Türkçe, anlaşılır metne çevirir.
/// Ham (İngilizce) sistem mesajları ekrana yansımaz.
String friendlyError(Object? e) {
  if (e == null) return 'Beklenmeyen bir hata oluştu.';
  if (e is String) return e;
  if (e is LocationPermissionException) return e.toString();

  if (e is FirebaseException) {
    if (e.plugin == 'firebase_auth') return authErrorMessage(e);
    switch (e.code) {
      case 'permission-denied':
        return 'Bu işlem için yetkiniz yok. (Firestore kurallarını kontrol edin.)';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'Sunucuya ulaşılamıyor. İnternet bağlantınızı kontrol edin.';
      case 'unauthenticated':
        return 'Oturumunuz geçersiz. Lütfen yeniden giriş yapın.';
      case 'not-found':
        return 'Kayıt bulunamadı.';
      default:
        return 'Sunucu hatası (kod: ${e.code}).';
    }
  }

  if (e is SocketException) return 'İnternet bağlantısı yok.';
  if (e is TimeoutException) return 'İşlem zaman aşımına uğradı. Tekrar deneyin.';
  if (e is FormatException) return 'Veri okunamadı. Lütfen tekrar deneyin.';

  if (e is PlatformException) {
    switch (e.code) {
      case 'network_error':
        return 'İnternet bağlantısı yok.';
      case 'sign_in_failed':
        return 'Google ile giriş yapılamadı. İnternet bağlantınızı ve Google yapılandırmasını (SHA-1) kontrol edin.';
      case 'photo_access_denied':
      case 'camera_access_denied':
        return 'Kamera veya galeri izni verilmedi. Telefon ayarlarından izin verin.';
      default:
        return 'İşlem tamamlanamadı (kod: ${e.code}).';
    }
  }

  // Kendi yazdığımız (Türkçe) Exception('...') mesajları olduğu gibi gösterilir.
  final text = e.toString();
  if (e is Exception && text.startsWith('Exception: ')) return text.substring(11);
  return 'Beklenmeyen bir hata oluştu.';
}
