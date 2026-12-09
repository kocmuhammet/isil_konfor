import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/settings_provider.dart';

Future<bool> showConsentDialog(BuildContext context, WidgetRef ref) async {
  if (ref.read(consentProvider)) {
    await Future<void>.microtask(() {
      ref.read(consentDecidedProvider.notifier).set(true);
    });
    return true;
  }

  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text('Veri Kullanımı ve Açık Rıza'),
      content: const SingleChildScrollView(
        child: Text(
          'Isıl konfor ve giyim önerisi üretmek için konum/hava durumu verileriniz '
          'ile (isteğe bağlı) Health Connect üzerinden aktarılan nabız, adım ve '
          'aktivite verileriniz işlenir. Onaylıyor musunuz?',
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
  ref.read(consentProvider.notifier).set(accepted);
  ref.read(consentDecidedProvider.notifier).set(true);
  return accepted;
}