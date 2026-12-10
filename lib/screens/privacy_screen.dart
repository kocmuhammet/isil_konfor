import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/feedback_provider.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/thermal_ml_provider.dart';
import '../services/consent_service.dart';
import '../services/csv_export.dart';
import '../utils/app_theme.dart';
import '../utils/error_messages.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';
import 'kvkk_screen.dart';
import 'welcome_screen.dart';

/// Veri ve Gizlilik: aydınlatma metni, açık rıza, verileri görüntüleme / CSV / silme.
class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  Future<bool?> _confirm(BuildContext context, String title, String text, {bool danger = false}) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(text, style: const TextStyle(height: 1.4)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              danger ? 'Sil' : 'Onayla',
              style: TextStyle(color: danger ? Colors.red : null),
            ),
          ),
        ],
      ),
    );
  }

  void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _showData(BuildContext context, WidgetRef ref) async {
    final user = FirebaseAuth.instance.currentUser;
    Map<String, dynamic>? profile;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        profile = doc.data();
      } catch (_) {}
    }
    final ml = ref.read(thermalMlProvider);
    final data = {
      'hesap': {
        'uid': user?.uid,
        'e-posta': user?.email,
        'telefon': user?.phoneNumber,
      },
      'profil': profile,
      'mlModeli': {
        'ornekSayisi': ml.sampleCount,
        'bias': ml.bias,
        'agirliklar': ml.weights,
      },
      'yerelGecmis': ref.read(historyStoreProvider).exportAll(),
      'geriBildirimler': ref.read(feedbackStoreProvider).items.map((e) => e.toMap()).toList(),
    };
    final text = JsonEncoder.withIndent('  ', (o) => o.toString()).convert(data);

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verilerim'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              text,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) _snack(context, 'Veriler panoya kopyalandı.');
            },
            child: const Text('Panoya kopyala'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat')),
        ],
      ),
    );
  }

  Future<void> _copyCsv(BuildContext context, WidgetRef ref) async {
    final items = ref.read(feedbackStoreProvider).items;
    if (items.isEmpty) {
      _snack(context, 'Henüz geri bildirim kaydınız yok.');
      return;
    }
    await Clipboard.setData(ClipboardData(text: feedbackToCsv(items)));
    if (context.mounted) {
      _snack(context, '${items.length} geri bildirim CSV olarak panoya kopyalandı.');
    }
  }

  Future<void> _clearLocal(BuildContext context, WidgetRef ref) async {
    final ok = await _confirm(
      context,
      'Yerel geçmişi sil',
      'Cihazdaki tüm konfor ve sağlık geçmişi, geri bildirimleriniz ve öğrenilen ML modeli sıfırlanacak. Bu işlem geri alınamaz.',
      danger: true,
    );
    if (ok != true) return;
    await ref.read(historyStoreProvider).clear();
    await ref.read(feedbackStoreProvider).clear();
    await ref.read(thermalMlProvider.notifier).resetModel();
    ref.read(historyVersionProvider.notifier).state++;
    ref.read(feedbackVersionProvider.notifier).state++;
    if (context.mounted) _snack(context, 'Yerel geçmiş, geri bildirimler ve ML modeli temizlendi.');
  }

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final ok = await _confirm(
      context,
      'Hesabı sil',
      'Hesabınız ve buluttaki profil verileriniz kalıcı olarak silinecek. Bu işlem geri alınamaz.',
      danger: true,
    );
    if (ok != true) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).delete();
      await ref.read(historyStoreProvider).clear();
      await ref.read(feedbackStoreProvider).clear();
      await ref.read(thermalMlProvider.notifier).resetModel();
      await user.delete();
      if (!context.mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!context.mounted) return;
      if (e.code == 'requires-recent-login') {
        _snack(
          context,
          'Profil verileriniz silindi. Giriş hesabının silinmesi için çıkış yapıp yeniden '
          'giriş yaptıktan hemen sonra tekrar deneyin.',
        );
      } else {
        _snack(context, authErrorMessage(e));
      }
    } catch (e) {
      if (context.mounted) _snack(context, 'Hesap silinemedi: ${friendlyError(e)}');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final consent = ref.watch(consentProvider);

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          'Veri ve Gizlilik',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.textPrimary),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 12),
          children: [
            const InfoNote(
              icon: Icons.verified_user_outlined,
              text:
                  '6698 sayılı KVKK kapsamında verileriniz yalnızca kişiselleştirilmiş ısıl konfor '
                  'analizi, giyim önerisi ve akademik araştırma için işlenir; reklam veya ticari amaçla paylaşılmaz.',
            ),
            const SizedBox(height: 16),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.description_outlined, color: p.primary),
                    title: Text('KVKK Aydınlatma Metni', style: TextStyle(color: p.textPrimary, fontSize: 14)),
                    trailing: Icon(Icons.chevron_right, color: p.textSecondary),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const KvkkScreen()),
                    ),
                  ),
                  Divider(height: 1, color: p.border),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    secondary: Icon(Icons.verified_user_outlined, color: p.primary),
                    title: Text('Açık rıza', style: TextStyle(color: p.textPrimary, fontSize: 14)),
                    subtitle: Text(
                      'Sağlık, Health Connect ve konfor geçmişimin cihazımda saklanmasına izin veriyorum.',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                    value: consent,
                    onChanged: (v) {
                      ref.read(consentProvider.notifier).set(v);
                      ref.read(consentDecidedProvider.notifier).set(true);
                      ConsentService.saveRemote(v);
                      _snack(
                        context,
                        v ? 'Rıza verildi. Geçmiş kaydı başladı.' : 'Rıza geri çekildi. Yeni kayıt yapılmayacak.',
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.data_object, color: p.primary),
                    title: Text('Verilerimi görüntüle', style: TextStyle(color: p.textPrimary, fontSize: 14)),
                    subtitle: Text(
                      'Hesap, profil, ML ağırlıkları ve geçmiş kayıtlarınız (kopyalanabilir)',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                    onTap: () => _showData(context, ref),
                  ),
                  Divider(height: 1, color: p.border),
                  ListTile(
                    leading: Icon(Icons.table_view_outlined, color: p.primary),
                    title: Text(
                      'Geri bildirimleri CSV olarak kopyala',
                      style: TextStyle(color: p.textPrimary, fontSize: 14),
                    ),
                    subtitle: Text(
                      'Model analizi için (notlar hariç tutulur)',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                    onTap: () => _copyCsv(context, ref),
                  ),
                  Divider(height: 1, color: p.border),
                  ListTile(
                    leading: Icon(Icons.history_toggle_off, color: p.primary),
                    title: Text('Yerel geçmişi sil', style: TextStyle(color: p.textPrimary, fontSize: 14)),
                    subtitle: Text(
                      'Cihazdaki konfor ve sağlık kayıtlarını siler',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                    onTap: () => _clearLocal(context, ref),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              color: Colors.red.withOpacity(0.06),
              borderColor: Colors.red.withOpacity(0.3),
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.delete_forever_outlined, color: Colors.red),
                title: const Text(
                  'Hesabımı ve verilerimi sil',
                  style: TextStyle(color: Colors.red, fontSize: 14, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Profil ve giriş hesabı kalıcı olarak silinir',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                onTap: () => _deleteAccount(context, ref),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
