import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/health_provider.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/steps_provider.dart';
import '../services/alert_engine.dart';
import '../services/notification_service.dart';
import '../services/permission_flow.dart';
import '../utils/app_navigator.dart';
import '../utils/app_theme.dart';
import '../utils/tr_date.dart';
import '../widgets/consent_dialog.dart';
import 'feedback_screen.dart';
import 'health_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'recommendations_screen.dart';

/// Alt menülü ana iskelet: Ana Sayfa, Öneriler, Sağlık, Geçmiş, Profil.
class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  DateTime _lastActiveDay = dateOnly(DateTime.now());

  final List<Widget> _pages = const [
    HomeScreen(),
    RecommendationsScreen(),
    HealthScreen(),
    HistoryScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.onTap = _openFromPayload;
    WidgetsBinding.instance.addPostFrameCallback((_) => _startup());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NotificationService.instance.onTap = null;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final today = dateOnly(DateTime.now());
      if (today != _lastActiveDay) {
        _lastActiveDay = today;
      }
      _refreshWatchData();
    }
  }

  Future<void> _refreshWatchData() async {
    await ref.read(biometricsProvider.notifier).refreshNow();
    if (!mounted) return;
    if (ref.read(biometricsProvider).connected) {
      await ref.read(stepsProvider.notifier).syncWithHealthConnect();
    }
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

    // 3) Saat verilerini açılışta tazele
    await _refreshWatchData();
    if (!mounted) return;

    // 4) Zamanlanmış bildirimleri yalnızca açık rıza varsa ve kurulu değilse ayarla
    if (ref.read(consentProvider)) {
      await NotificationService.instance.applySchedule(
        daily: ref.read(notifDailyProvider),
        feedback: ref.read(notifFeedbackProvider),
      );
    }

    // 5) Bir bildirime dokunularak açıldıysa ilgili sayfaya git
    final launch = await NotificationService.instance.launchPayload();
    final pending = NotificationService.instance.takePending();
    final payload = launch ?? pending;
    if (payload != null) _openFromPayload(payload);
  }

  void _openFromPayload(String payload) {
    final nav = appNavigatorKey.currentState;
    if (nav == null) return;
    if (payload == 'feedback' || payload.startsWith('feedback:')) {
      // 'feedback:<oy>' bildirimdeki hızlı oy düğmesinden gelir.
      final vote = payload.contains(':') ? int.tryParse(payload.split(':').last) : null;
      nav.push(MaterialPageRoute(builder: (_) => FeedbackScreen(initialVote: vote)));
    } else {
      nav.push(MaterialPageRoute(builder: (_) => const RecommendationsScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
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
  }
}