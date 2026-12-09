import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/settings_provider.dart';

const String _kConsentAcceptedKey = 'kvkk_health_consent_accepted_v1';

class ConsentService {
  ConsentService(this._prefs);

  final SharedPreferences _prefs;

  bool get hasAcceptedConsent => _prefs.getBool(_kConsentAcceptedKey) ?? false;

  Future<void> setConsentAccepted(bool accepted) async {
    await _prefs.setBool(_kConsentAcceptedKey, accepted);
  }
}

final consentServiceProvider = Provider<ConsentService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ConsentService(prefs);
});

/// main_screen.dart tarafından çağrılan veri işleme ve Health Connect onay diyaloğu.
Future<bool> showConsentDialog(BuildContext context, WidgetRef ref) async {
  final service = ref.read(consentServiceProvider);
  if (service.hasAcceptedConsent) return true;

  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text('Veri Kullanımı ve Onay'),
      content: const SingleChildScrollView(
        child: Text(
          'Isıl konfor ve giyim önerisi hesaplamak için konum/hava durumu verileri '
          'ile (isteğe bağlı) Google Health Connect üzerinden aktarılan nabız ve '
          'adım verileriniz işlenir. Onaylıyor musunuz?',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Reddet'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Onaylıyorum'),
        ),
      ],
    ),
  );

  final accepted = result ?? false;
  await service.setConsentAccepted(accepted);
  return accepted;
}