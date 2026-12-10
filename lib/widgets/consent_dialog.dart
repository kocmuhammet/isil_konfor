import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/settings_provider.dart';
import '../screens/kvkk_screen.dart';
import '../services/consent_service.dart';

/// İlk açılışta gösterilen KVKK aydınlatma + açık rıza penceresi.
Future<void> showConsentDialog(BuildContext context, WidgetRef ref) {
  void decide(BuildContext ctx, bool granted) {
    ref.read(consentProvider.notifier).set(granted);
    ref.read(consentDecidedProvider.notifier).set(true);
    ConsentService.saveRemote(granted);
    Navigator.pop(ctx);
  }

  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text('Verileriniz ve gizlilik'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Isıl Konfor; konumunuzu, telefon adım sayınızı, (isteğe bağlı) Google Health Connect '
              'üzerinden gelen nabız/vücut ısısı verilerinizi ve konfor skorunuzu size özel öneri ve '
              'geçmiş analizi sunmak için işler.\n\n'
              'Sağlık verileri özel nitelikli kişisel veridir. Geçmiş kayıtlarının cihazınızda '
              'saklanması ve anonim araştırma analizleri için açık rızanız gerekir. Rızayı dilediğiniz '
              'zaman Profil > Veri ve Gizlilik bölümünden geri çekebilirsiniz.',
              style: TextStyle(height: 1.4, fontSize: 13),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => Navigator.push(
                ctx,
                MaterialPageRoute(builder: (_) => const KvkkScreen()),
              ),
              icon: const Icon(Icons.description_outlined),
              label: const Text('Aydınlatma metnini oku'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => decide(ctx, false),
          child: const Text('Kabul etmiyorum'),
        ),
        ElevatedButton(
          onPressed: () => decide(ctx, true),
          child: const Text('Kabul ediyorum'),
        ),
      ],
    ),
  );
}
