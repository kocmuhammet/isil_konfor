import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart'; // Tarih formatlamak için (Gerekirse pubspec'ten ekle, ama genelde yüklüdür)

import '../providers/location_provider.dart';
import '../utils/constants.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/user_model.dart';
import 'welcome_screen.dart';

// Firestore'daki anlık kullanıcı verisini canlı (real-time) dinleyen Provider
final userStreamProvider = StreamProvider.autoDispose<UserModel?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return const Stream.empty();
  
  return FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots().map((doc) {
    if (doc.exists && doc.data() != null) {
      return UserModel.fromMap(doc.data()!);
    }
    return null;
  });
});

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  // Dinamik Yaş Hesaplama
  String _calculateAge(DateTime? dob) {
    if (dob == null) return 'Girilmedi';
    final now = DateTime.now();
    int age = now.year - dob.year;
    if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age.toString();
  }

  // Dinamik Vücut Kitle İndeksi (BMI) Hesaplama
  String _calculateBMI(double? weight, double? height) {
    if (weight == null || height == null || height == 0) return 'Girilmedi';
    double heightInMeters = height / 100;
    double bmi = weight / (heightInMeters * heightInMeters);
    return bmi.toStringAsFixed(1);
  }

  // BMI Durumu
  String _getBMIStatus(double? weight, double? height) {
    if (weight == null || height == null || height == 0) return '';
    double heightInMeters = height / 100;
    double bmi = weight / (heightInMeters * heightInMeters);
    if (bmi < 18.5) return '(Zayıf)';
    if (bmi < 24.9) return '(Normal)';
    if (bmi < 29.9) return '(Fazla Kilolu)';
    return '(Obezite)';
  }

  // Bilgileri Güncelleme Ekranı (Bottom Sheet)
  void _showEditModal(BuildContext context, WidgetRef ref, UserModel currentUser) {
    final TextEditingController heightController = TextEditingController(text: currentUser.height?.toString() ?? '');
    final TextEditingController weightController = TextEditingController(text: currentUser.weight?.toString() ?? '');
    DateTime? selectedDate = currentUser.birthDate;
    String? selectedGender = currentUser.gender;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Klavyenin üstüne çıkabilmesi için
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20, right: 20, top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Kişisel Bilgileri Düzenle', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 20),
                    
                    // Doğum Tarihi Seçici
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Doğum Tarihi'),
                      subtitle: Text(selectedDate != null 
                          ? "${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}" 
                          : "Seçilmedi"),
                      trailing: const Icon(Icons.calendar_month, color: AppColors.primaryGreen),
                      onTap: () async {
                        DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate ?? DateTime(2000),
                          firstDate: DateTime(1920),
                          lastDate: DateTime.now(),
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: AppColors.primaryGreen,
                                  onPrimary: Colors.white,
                                  onSurface: Colors.black,
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null) setState(() => selectedDate = picked);
                      },
                    ),
                    
                    // Cinsiyet Seçici
                    DropdownButtonFormField<String>(
                      value: selectedGender,
                      decoration: const InputDecoration(labelText: 'Cinsiyet'),
                      items: ['Erkek', 'Kadın', 'Belirtmek İstemiyorum']
                          .map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                      onChanged: (val) => setState(() => selectedGender = val),
                    ),
                    const SizedBox(height: 16),
                    
                    // Boy ve Kilo
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: heightController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Boy (cm)', suffixText: 'cm'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: weightController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Kilo (kg)', suffixText: 'kg'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    
                    // Kaydet Butonu
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                      onPressed: () async {
                        final updatedUser = UserModel(
                          uid: currentUser.uid,
                          email: currentUser.email,
                          name: currentUser.name,
                          birthDate: selectedDate,
                          gender: selectedGender,
                          height: double.tryParse(heightController.text),
                          weight: double.tryParse(weightController.text),
                        );
                        await ref.read(firestoreServiceProvider).updateUser(updatedUser);
                        if (context.mounted) Navigator.pop(context);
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationAsyncValue = ref.watch(locationNameProvider);
    final userAsyncValue = ref.watch(userStreamProvider); // Firestore'dan gelen anlık veri

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundWhite,
        elevation: 0,
        title: const Text('Profil', style: TextStyle(color: AppColors.textDark, fontSize: 18, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: userAsyncValue.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Bir hata oluştu: $err')),
        data: (user) {
          if (user == null) return const Center(child: Text('Kullanıcı verisi bulunamadı.'));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kullanıcı Bilgi Kartı
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          Container(
                            height: 80, width: 80,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.teal.shade100, border: Border.all(color: Colors.white, width: 3)),
                            child: const Icon(Icons.person, size: 50, color: Colors.teal),
                          ),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: const Icon(Icons.camera_alt_outlined, size: 16, color: AppColors.primaryGreen),
                          ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.email.split('@').first.toUpperCase(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                            Text(user.email, style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textGrey),
                                const SizedBox(width: 4),
                                const Expanded(child: Text('Konum', style: TextStyle(fontSize: 10, color: AppColors.textGrey))),
                                locationAsyncValue.when(
                                  data: (locationName) => Text(locationName, style: const TextStyle(color: AppColors.textGrey, fontSize: 14)),
                                  loading: () => const Text('Aranıyor...', style: TextStyle(color: AppColors.textGrey, fontSize: 14)),
                                  error: (err, stack) => const Text('Bulunamadı', style: TextStyle(color: AppColors.textGrey, fontSize: 14)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Kişisel Bilgiler (Firestore'dan Besleniyor)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10)],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.person_outline, color: AppColors.primaryGreen),
                              SizedBox(width: 8),
                              Text('Kişisel Bilgiler', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            ],
                          ),
                          InkWell(
                            onTap: () => _showEditModal(context, ref, user), // Düzenle Butonu Tıklaması
                            child: Row(
                              children: [
                                const Text('Düzenle', style: TextStyle(fontSize: 12, color: AppColors.primaryGreen, fontWeight: FontWeight.bold)),
                                const SizedBox(width: 4),
                                Icon(Icons.edit_outlined, size: 14, color: Colors.green.shade700),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _buildInfoRow(Icons.calendar_month, 'Yaş', _calculateAge(user.birthDate)),
                      const Divider(height: 16),
                      _buildInfoRow(Icons.transgender, 'Cinsiyet', user.gender ?? 'Girilmedi'),
                      const Divider(height: 16),
                      _buildInfoRow(Icons.height, 'Boy', user.height != null ? '${user.height} cm' : 'Girilmedi'),
                      const Divider(height: 16),
                      _buildInfoRow(Icons.monitor_weight_outlined, 'Kilo', user.weight != null ? '${user.weight} kg' : 'Girilmedi'),
                      const Divider(height: 16),
                      _buildInfoRowWithSpecialValue(
                        Icons.speed,
                        'Vücut Kitle İndeksi (BMI)',
                        _calculateBMI(user.weight, user.height),
                        _getBMIStatus(user.weight, user.height),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Hedeflerim
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.track_changes, color: AppColors.primaryGreen),
                        SizedBox(width: 8),
                        Text('Hedeflerim', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                    Text('Hedefleri Düzenle', style: TextStyle(fontSize: 12, color: Colors.green.shade700)),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildGoalCard(Icons.favorite_border, 'Daha İyi Konfor', 'İdeal ısıl konforu korumak'),
                    const SizedBox(width: 8),
                    _buildGoalCard(Icons.directions_run, 'Sağlıklı Yaşam', 'Sağlık verilerini optimize etmek'),
                    const SizedBox(width: 8),
                    _buildGoalCard(Icons.checkroom, 'Doğru Giyim', 'Hava koşullarına uygun giyim'),
                  ],
                ),
                const SizedBox(height: 24),

                // Ayarlar Listesi
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10)],
                  ),
                  child: Column(
                    children: [
                      _buildSettingsTile(Icons.notifications_none, 'Bildirim Ayarları'),
                      const Divider(height: 1, indent: 40),
                      _buildSettingsTile(Icons.shield_outlined, 'Veri ve Gizlilik'),
                      const Divider(height: 1, indent: 40),
                      _buildSettingsTile(Icons.settings_outlined, 'Uygulama Ayarları'),
                      const Divider(height: 1, indent: 40),
                      _buildSettingsTile(Icons.help_outline, 'Yardım ve Destek'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Çıkış Yap Butonu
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
                    label: const Text('Çıkış Yap', style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(color: Colors.redAccent.withOpacity(0.2)),
                      backgroundColor: Colors.redAccent.withOpacity(0.05),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String title, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primaryGreen),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(fontSize: 12, color: AppColors.textDark)),
          ],
        ),
        Text(value, style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
      ],
    );
  }

  Widget _buildInfoRowWithSpecialValue(IconData icon, String title, String value1, String value2) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primaryGreen),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(fontSize: 12, color: AppColors.textDark)),
          ],
        ),
        Row(
          children: [
            Text(value1, style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
            const SizedBox(width: 4),
            Text(value2, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green.shade700)),
          ],
        ),
      ],
    );
  }

  Widget _buildGoalCard(IconData icon, String title, String subtitle) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(color: AppColors.primaryGreen, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textDark)),
            const SizedBox(height: 4),
            Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 9, color: AppColors.textGrey)),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTile(IconData icon, String title) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primaryGreen),
      title: Text(title, style: const TextStyle(fontSize: 14)),
      trailing: Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey.shade400),
      onTap: () {},
    );
  }
}