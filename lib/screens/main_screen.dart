import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../services/alert_engine.dart';
import '../services/notification_service.dart';
import '../services/permission_flow.dart';
import '../utils/app_navigator.dart';
import '../utils/app_theme.dart';
import '../widgets/consent_dialog.dart';
import 'feedback_screen.dart';
import 'health_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart'; // userStreamProvider buradan geliyor
import '../providers/user_provider.dart';
import 'recommendations_screen.dart';

/// Alt menülü ana iskelet: Ana Sayfa, Öneriler, Sağlık, Geçmiş, Profil.
class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const HomeScreen(),
    const RecommendationsScreen(),
    const HealthScreen(),
    const HistoryScreen(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    NotificationService.instance.onTap = _openFromPayload;
    WidgetsBinding.instance.addPostFrameCallback((_) => _startup());
  }

  @override
  void dispose() {
    NotificationService.instance.onTap = null;
    super.dispose();
  }

  Future<void> _startup() async {
    if (!mounted) return;
    // Arka plan görevleri: geçmiş kaydı ve uyarı motoru
    ref.read(historyRecorderProvider);
    ref.read(alertEngineProvider);

    // 1) KVKK aydınlatma + açık rıza
    if (!ref.read(consentDecidedProvider)) {
      await showConsentDialog(context, ref);
    }
    if (!mounted) return;

    // 2) İzinler: sırayla (konum -> fiziksel aktivite -> bildirim)
    await runPermissionOnboarding(context, ref);
    if (!mounted) return;

    // 3) Zamanlanmış bildirimleri kur
    await NotificationService.instance.applySchedule(
      daily: ref.read(notifDailyProvider),
      feedback: ref.read(notifFeedbackProvider),
    );

    // 4) Bir bildirime dokunularak açıldıysa ilgili sayfaya git
    final launch = await NotificationService.instance.launchPayload();
    final pending = NotificationService.instance.takePending();
    final payload = launch ?? pending;
    if (payload != null) _openFromPayload(payload);
  }

  void _openFromPayload(String payload) {
    final nav = appNavigatorKey.currentState;
    if (nav == null) return;
    if (payload == 'feedback') {
      nav.push(MaterialPageRoute(builder: (_) => const FeedbackScreen()));
    } else {
      nav.push(MaterialPageRoute(builder: (_) => const RecommendationsScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    
    // Profil sayfasında oluşturduğumuz stream'i dinliyoruz
    final userAsyncValue = ref.watch(userStreamProvider);

    return userAsyncValue.when(
      loading: () => Scaffold(
        backgroundColor: p.card,
        body: Center(child: CircularProgressIndicator(color: p.navActive)),
      ),
      error: (err, stack) => Scaffold(
        backgroundColor: p.card,
        body: Center(child: Text('Bir hata oluştu: $err', style: TextStyle(color: p.textPrimary))),
      ),
      data: (user) {
        // Kullanıcının boy, kilo veya doğum tarihi verilerinden biri eksik mi?
        bool isProfileIncomplete = user != null &&
            (user.birthDate == null || user.height == null || user.weight == null);

        return Scaffold(
          // Eksik bilgi varsa ve Profil sekmesinde DEĞİLSE uyarı ekranı göster
          // Kullanıcı Profil sekmesine geçtiğinde (index 4) formu görüp doldurabilir
          body: isProfileIncomplete && _selectedIndex != 4
              ? _buildIncompleteProfileScreen(p)
              : IndexedStack(index: _selectedIndex, children: _pages),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              color: p.card,
              border: Border(top: BorderSide(color: p.border)),
            ),
            child: BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: (index) => setState(() => _selectedIndex = index),
              type: BottomNavigationBarType.fixed,
              backgroundColor: p.card,
              selectedItemColor: p.navActive,
              unselectedItemColor: p.textSecondary,
              selectedFontSize: 12,
              unselectedFontSize: 12,
              elevation: 0,
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined),
                  activeIcon: Icon(Icons.home),
                  label: 'Ana Sayfa',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.checkroom_outlined),
                  activeIcon: Icon(Icons.checkroom),
                  label: 'Öneriler',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.favorite_border),
                  activeIcon: Icon(Icons.favorite),
                  label: 'Sağlık',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.bar_chart_outlined),
                  activeIcon: Icon(Icons.bar_chart),
                  label: 'Geçmiş',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline),
                  activeIcon: Icon(Icons.person),
                  label: 'Profil',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Yeni kullanıcıyı karşılayan ve bilgi doldurmaya zorlayan tasarım
  Widget _buildIncompleteProfileScreen(dynamic p) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.person_add_alt_1_outlined, size: 60, color: p.navActive),
            const SizedBox(height: 16),
            Text(
              'Aramıza Hoş Geldin!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: p.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              'Sana bilimsel temelli ısıl konfor ve giyim önerileri sunabilmemiz için fiziksel özelliklerini tamamlaman gerekiyor.',
              style: TextStyle(fontSize: 14, color: p.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: p.navActive,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                // Kullanıcıyı direkt Profil (index 4) sayfasına yönlendirir
                setState(() => _selectedIndex = 4);
              },
              child: const Text('Profilimi Tamamla', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}