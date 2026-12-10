import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../models/user_model.dart';
import '../providers/health_provider.dart';
import '../providers/location_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/steps_provider.dart';
import '../providers/user_provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_theme.dart';
import '../utils/error_messages.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';
import 'feedback_screen.dart';
import 'help_screen.dart';
import 'notification_settings_screen.dart';
import 'privacy_screen.dart';
import 'settings_screen.dart';
import 'welcome_screen.dart';

class _Goal {
  final String id;
  final IconData icon;
  final String title;
  final String subtitle;
  const _Goal(this.id, this.icon, this.title, this.subtitle);
}

const List<_Goal> _allGoals = [
  _Goal('comfort', Icons.favorite_border, 'Daha İyi Konfor', 'İdeal ısıl konforu korumak'),
  _Goal('health', Icons.directions_run, 'Sağlıklı Yaşam', 'Sağlık verilerini optimize etmek'),
  _Goal('clothing', Icons.checkroom, 'Doğru Giyim', 'Hava koşullarına uygun giyim'),
  _Goal('activity', Icons.directions_walk, 'Aktif Kalmak', 'Günlük adım hedefine ulaşmak'),
  _Goal('protection', Icons.shield_outlined, 'Isıl Stresten Korunma', 'Aşırı sıcak ve soğuktan korunmak'),
];

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  String _displayName(UserModel u) {
    final n = u.name?.trim() ?? '';
    if (n.isNotEmpty) return n;
    final dn = FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '';
    if (dn.isNotEmpty) return dn;
    final prefix = u.email.split('@').first;
    return prefix.isNotEmpty ? prefix : 'Kullanıcı';
  }

  String _contact(UserModel u) {
    if (u.email.isNotEmpty) return u.email;
    return FirebaseAuth.instance.currentUser?.phoneNumber ?? '';
  }

  String _calculateAge(DateTime? dob) {
    if (dob == null) return 'Girilmedi';
    final now = DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) age--;
    return age.toString();
  }

  double? _bmi(double? weight, double? height) {
    if (weight == null || height == null || height == 0) return null;
    final m = height / 100;
    return weight / (m * m);
  }

  String _bmiStatus(double? bmi) {
    if (bmi == null) return '';
    if (bmi < 18.5) return '(Zayıf)';
    if (bmi < 24.9) return '(Normal)';
    if (bmi < 29.9) return '(Fazla Kilolu)';
    return '(Obezite)';
  }

  // ---------------------------------------------------------------
  // Kişisel bilgileri düzenle
  // ---------------------------------------------------------------
  void _showEditModal(BuildContext context, WidgetRef ref, UserModel current) {
    final nameC = TextEditingController(text: current.name ?? '');
    final heightC = TextEditingController(text: current.height?.toString() ?? '');
    final weightC = TextEditingController(text: current.weight?.toString() ?? '');
    DateTime? selectedDate = current.birthDate;
    String? selectedGender = current.gender;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Kişisel Bilgileri Düzenle',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameC,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Ad Soyad'),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Doğum Tarihi'),
                      subtitle: Text(
                        selectedDate != null
                            ? '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}'
                            : 'Seçilmedi',
                      ),
                      trailing: Icon(Icons.calendar_month, color: context.palette.primary),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate ?? DateTime(2000),
                          firstDate: DateTime(1920),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) setState(() => selectedDate = picked);
                      },
                    ),
                    DropdownButtonFormField<String>(
                      value: selectedGender,
                      decoration: const InputDecoration(labelText: 'Cinsiyet'),
                      items: const ['Erkek', 'Kadın', 'Belirtmek İstemiyorum']
                          .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                          .toList(),
                      onChanged: (val) => setState(() => selectedGender = val),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: heightC,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Boy (cm)', suffixText: 'cm'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: weightC,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Kilo (kg)', suffixText: 'kg'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                      onPressed: () async {
                        final h = double.tryParse(heightC.text.replaceAll(',', '.'));
                        final w = double.tryParse(weightC.text.replaceAll(',', '.'));
                        if ((h != null && (h < 100 || h > 250)) || (w != null && (w < 30 || w > 300))) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Boy 100-250 cm, kilo 30-300 kg arasında olmalı.')),
                          );
                          return;
                        }
                        final updated = UserModel(
                          uid: current.uid,
                          email: current.email,
                          name: nameC.text.trim().isEmpty ? null : nameC.text.trim(),
                          birthDate: selectedDate,
                          gender: selectedGender,
                          height: h,
                          weight: w,
                        );
                        await ref.read(firestoreServiceProvider).updateUser(updated);
                        if (sheetContext.mounted) Navigator.pop(sheetContext);
                      },
                      child: const Text('Kaydet'),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------
  // Hedefleri düzenle
  // ---------------------------------------------------------------
  void _showGoalsModal(BuildContext context, WidgetRef ref) {
    final selected = <String>{...ref.read(goalsProvider)};

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Hedeflerim',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Önem verdiğiniz hedefleri seçin (en az 1).',
                      style: TextStyle(fontSize: 12, color: context.palette.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            for (final g in _allGoals)
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                value: selected.contains(g.id),
                                title: Text(g.title),
                                subtitle: Text(g.subtitle, style: const TextStyle(fontSize: 12)),
                                secondary: Icon(g.icon, color: context.palette.primary),
                                onChanged: (v) => setState(() {
                                  if (v == true) {
                                    selected.add(g.id);
                                  } else {
                                    selected.remove(g.id);
                                  }
                                }),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                      onPressed: selected.isEmpty
                          ? null
                          : () {
                              final ordered = [
                                for (final g in _allGoals)
                                  if (selected.contains(g.id)) g.id,
                              ];
                              ref.read(goalsProvider.notifier).set(ordered);
                              Navigator.pop(sheetContext);
                            },
                      child: const Text('Kaydet'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final locationAsync = ref.watch(locationNameProvider);
    final userAsync = ref.watch(userStreamProvider);
    final goalIds = ref.watch(goalsProvider);
    final bio = ref.watch(biometricsProvider);

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          'Profil',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.textPrimary),
        ),
        centerTitle: true,
      ),
      body: userAsync.when(
        loading: () => Center(child: CircularProgressIndicator(color: p.primary)),
        error: (err, stack) => Center(child: Text(friendlyError(err))),
        data: (user) {
          if (user == null) {
            return Center(
              child: Text('Kullanıcı verisi bulunamadı.', style: TextStyle(color: p.textSecondary)),
            );
          }
          final bmi = _bmi(user.weight, user.height);
          final goals = _allGoals.where((g) => goalIds.contains(g.id)).toList();

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kullanıcı kartı
                AppCard(
                  color: p.primarySoft,
                  borderColor: p.primarySoft,
                  child: Row(
                    children: [
                      _avatar(context, ref, user, p),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    _displayName(user),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                InkWell(
                                  onTap: () => _editName(context, ref, user),
                                  customBorder: const CircleBorder(),
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Icon(Icons.edit_outlined, size: 18, color: p.primary),
                                  ),
                                ),
                              ],
                            ),
                            if (_contact(user).isNotEmpty)
                              Text(
                                _contact(user),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: p.textSecondary),
                              ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.location_on_outlined, size: 14, color: p.textSecondary),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: locationAsync.when(
                                    data: (name) => Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                                    ),
                                    loading: () => Text(
                                      'Aranıyor...',
                                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                                    ),
                                    error: (e, s) => Text(
                                      'Bulunamadı',
                                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Kişisel bilgiler
                AppCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(Icons.person_outline, color: p.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Kişisel Bilgiler',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => _showEditModal(context, ref, user),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Row(
                                children: [
                                  Text(
                                    'Düzenle',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: p.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Icons.edit_outlined, size: 14, color: p.primary),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      Divider(height: 24, color: p.border),
                      _infoRow(p, Icons.calendar_month, 'Yaş', _calculateAge(user.birthDate)),
                      Divider(height: 16, color: p.border),
                      _infoRow(p, Icons.transgender, 'Cinsiyet', user.gender ?? 'Girilmedi'),
                      Divider(height: 16, color: p.border),
                      _infoRow(p, Icons.height, 'Boy', user.height != null ? '${user.height} cm' : 'Girilmedi'),
                      Divider(height: 16, color: p.border),
                      _infoRow(
                        p,
                        Icons.monitor_weight_outlined,
                        'Kilo',
                        user.weight != null ? '${user.weight} kg' : 'Girilmedi',
                      ),
                      Divider(height: 16, color: p.border),
                      _infoRow(
                        p,
                        Icons.speed,
                        'Vücut Kitle İndeksi (BMI)',
                        bmi == null ? 'Girilmedi' : '${bmi.toStringAsFixed(1)} ${_bmiStatus(bmi)}',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

   // Akıllı Saat ve Veri Kaynağı
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.watch_outlined, color: p.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Akıllı Saat Bağlantısı',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        !bio.connected
                            ? 'Akıllı saat bağlı değil; tüm sağlık verileri 0 olarak gösterilir. Uyku, kalori, adım, nabız, aktif süre ve HRV verilerini geçmişiyle çekmek için saatinizi bağlayın.'
                            : 'Bağlı kaynak: ${bio.sourceLabel} · Son nabız: ${bio.heartRate} bpm · Uyku: ${bio.sleepHours.toStringAsFixed(1)} sa.',
                        style: TextStyle(fontSize: 12, color: p.textSecondary, height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final ok =
                                await ref.read(biometricsProvider.notifier).connectWatch();
                            if (ok) {
                              await ref.read(stepsProvider.notifier).syncWithHealthConnect();
                            }
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? 'Akıllı saat bağlandı ve tüm veriler Health Connect üzerinden eşitlendi.'
                                      : 'Health Connect izni verilmedi.',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.watch),
                          label: Text(
                            !bio.connected ? 'Akıllı Saat Bağla' : 'Saat Verilerini Eşitle',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Hedefler
                Row(
                  children: [
                    Icon(Icons.track_changes, color: p.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Hedeflerim',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => _showGoalsModal(context, ref),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Text(
                          'Hedefleri Düzenle',
                          style: TextStyle(
                            fontSize: 12,
                            color: p.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (goals.isEmpty)
                  Text('Henüz hedef seçmediniz.', style: TextStyle(color: p.textSecondary))
                else
                  AdaptiveGrid(
                    minItemWidth: 100,
                    maxColumns: 3,
                    spacing: 8,
                    children: [for (final g in goals) _goalCard(p, g)],
                  ),
                const SizedBox(height: 20),

                // Menü
                Material(
                  color: p.card,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: p.border),
                  ),
                  child: Column(
                    children: [
                      _menuTile(context, p, Icons.sentiment_satisfied_alt_outlined, 'Konfor Geri Bildirimi',
                          const FeedbackScreen()),
                      Divider(height: 1, indent: 56, color: p.border),
                      _menuTile(context, p, Icons.notifications_none, 'Bildirim Ayarları',
                          const NotificationSettingsScreen()),
                      Divider(height: 1, indent: 56, color: p.border),
                      _menuTile(context, p, Icons.shield_outlined, 'Veri ve Gizlilik', const PrivacyScreen()),
                      Divider(height: 1, indent: 56, color: p.border),
                      _menuTile(context, p, Icons.settings_outlined, 'Uygulama Ayarları', const SettingsScreen()),
                      Divider(height: 1, indent: 56, color: p.border),
                      _menuTile(context, p, Icons.help_outline, 'Yardım ve Destek', const HelpScreen()),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Çıkış
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await ref.read(authServiceProvider).signOut();
                      if (!context.mounted) return;
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (context) => const WelcomeScreen()),
                        (route) => false,
                      );
                    },
                    icon: const Icon(Icons.logout, color: Colors.redAccent),
                    label: const Text(
                      'Çıkış Yap',
                      style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(color: Colors.redAccent.withOpacity(0.3)),
                      backgroundColor: Colors.redAccent.withOpacity(0.06),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------
  // Fotoğraf ve ad
  // ---------------------------------------------------------------
  Uint8List? _photoBytes(UserModel u) {
    final b = u.photoBase64;
    if (b == null || b.isEmpty) return null;
    try {
      return base64Decode(b);
    } catch (_) {
      return null;
    }
  }

  Widget _avatar(BuildContext context, WidgetRef ref, UserModel user, AppPalette p) {
    final bytes = _photoBytes(user);
    return GestureDetector(
      onTap: () => _showPhotoSheet(context, ref, user, bytes != null),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: 38,
            backgroundColor: Colors.teal.shade100,
            backgroundImage: bytes != null ? MemoryImage(bytes) : null,
            child: bytes == null ? const Icon(Icons.person, size: 42, color: Colors.teal) : null,
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: p.card,
                shape: BoxShape.circle,
                border: Border.all(color: p.border),
              ),
              child: Icon(Icons.photo_camera_outlined, size: 16, color: p.primary),
            ),
          ),
        ],
      ),
    );
  }

  void _showPhotoSheet(BuildContext context, WidgetRef ref, UserModel user, bool hasPhoto) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galeriden seç'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickPhoto(context, ref, user, ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Fotoğraf çek'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickPhoto(context, ref, user, ImageSource.camera);
              },
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Fotoğrafı kaldır', style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  try {
                    await ref.read(firestoreServiceProvider).removePhoto(user.uid);
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Fotoğraf kaldırılamadı.')),
                      );
                    }
                  }
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _pickPhoto(
    BuildContext context,
    WidgetRef ref,
    UserModel user,
    ImageSource source,
  ) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 70,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      await ref.read(firestoreServiceProvider).updateFields(
        user.uid,
        {'photoBase64': base64Encode(bytes)},
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil fotoğrafı güncellendi.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Fotoğraf yüklenemedi: ${friendlyError(e)}')),
        );
      }
    }
  }

  Future<void> _editName(BuildContext context, WidgetRef ref, UserModel user) async {
    final controller = TextEditingController(text: _displayName(user) == 'Kullanıcı' ? '' : _displayName(user));
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Adını düzenle'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLength: 40,
          decoration: const InputDecoration(labelText: 'Ad Soyad'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    if (newName == null || newName.isEmpty) return;
    try {
      await ref.read(firestoreServiceProvider).updateFields(user.uid, {'name': newName});
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ad kaydedilemedi: ${friendlyError(e)}')),
        );
      }
    }
  }

  Widget _infoRow(AppPalette p, IconData icon, String title, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: p.primary),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: Text(title, style: TextStyle(fontSize: 12.5, color: p.textPrimary)),
        ),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, color: p.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _goalCard(AppPalette p, _Goal g) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: p.primary, shape: BoxShape.circle),
            child: Icon(g.icon, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            g.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: p.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            g.subtitle,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: p.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _menuTile(BuildContext context, AppPalette p, IconData icon, String title, Widget page) {
    return ListTile(
      leading: Icon(icon, color: p.primary),
      title: Text(title, style: TextStyle(fontSize: 14, color: p.textPrimary)),
      trailing: Icon(Icons.arrow_forward_ios, size: 14, color: p.textSecondary),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
    );
  }
}