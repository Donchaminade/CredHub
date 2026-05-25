import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:moovmoney_refonte/core/theme/app_theme.dart';
import 'package:moovmoney_refonte/providers/app_state.dart';
import 'package:moovmoney_refonte/screens/lock_screen.dart';
import 'package:moovmoney_refonte/screens/main_shell.dart';
import 'package:moovmoney_refonte/screens/recovery_setup_screen.dart';
import 'package:moovmoney_refonte/screens/splash_screen.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: AppTheme.surfaceDark,
    ),
  );
  runApp(const CredHubApp());
}

class CredHubApp extends StatelessWidget {
  const CredHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState()..bootstrap(),
      child: MaterialApp(
        title: 'CredHub',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const AppRouter(),
      ),
    );
  }
}

enum _AppPhase { splash, ready }

class AppRouter extends StatefulWidget {
  const AppRouter({super.key});

  @override
  State<AppRouter> createState() => _AppRouterState();
}

class _AppRouterState extends State<AppRouter> with WidgetsBindingObserver {
  _AppPhase _phase = _AppPhase.splash;
  bool _wasBackgrounded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _wasBackgrounded = true;
    }
    if (state == AppLifecycleState.resumed && _wasBackgrounded) {
      final app = context.read<AppState>();
      if (app.isUnlocked) {
        app.softLock();
      }
      _wasBackgrounded = false;
    }
  }

  Future<void> _onSplashFinished() async {
    final app = context.read<AppState>();
    while (app.isLoading) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }

    if (!mounted) return;

    setState(() => _phase = _AppPhase.ready);

    if (app.isPinConfigured && app.deviceUnlockEnabled) {
      final ok = await app.unlockWithDeviceLock();
      if (ok && mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    if (_phase == _AppPhase.splash) {
      return SplashScreen(onFinished: _onSplashFinished);
    }

    if (!app.isPinConfigured) {
      return const LockScreen(isSetup: true);
    }

    if (!app.isUnlocked) {
      return const LockScreen(isSetup: false);
    }

    if (app.needsRecoverySetup) {
      return RecoverySetupScreen(pin: app.lastUnlockedPin ?? '');
    }

    return const MainShell();
  }
}
