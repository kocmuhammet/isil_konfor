// lib/widgets/consent_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/consent_service.dart';

export '../services/consent_service.dart' show showConsentDialog;

class ConsentStatusBanner extends ConsumerWidget {
  const ConsentStatusBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accepted = ref.watch(consentServiceProvider).hasAcceptedConsent;
    return Text(
      accepted ? 'Veri işleme onayı verildi.' : 'Veri işleme onayı bekleniyor.',
      style: const TextStyle(fontSize: 12),
    );
  }
}