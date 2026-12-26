import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/di/service_locator.dart';
import '../core/utils/app_motion.dart';
import '../features/backup/data/backup_service.dart';
import '../features/app_lock/data/app_lock_service.dart';
import '../features/app_lock/presentation/app_lock_screen.dart';
import 'router/app_router.dart';
import 'localization/app_localizations.dart';
import 'splash_screen.dart';
import 'theme/app_theme.dart';

class DaftariApp extends StatefulWidget {
  const DaftariApp({
    super.key,
    this.initialRestoreRecoveryRequired = false,
    this.initialAppLocked = false,
    this.initialOnboardingDone = true,
  });

  final bool initialRestoreRecoveryRequired;
  final bool initialAppLocked;
  final bool initialOnboardingDone;

  static final ValueNotifier<Locale> localeNotifier = ValueNotifier(
    const Locale('ar'),
  );
  static final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier(
    ThemeMode.system,
  );

  @override
  State<DaftariApp> createState() => _DaftariAppState();
}

class _DaftariAppState extends State<DaftariApp> with WidgetsBindingObserver {
  Locale _locale = const Locale('ar');
  ThemeMode _themeMode = ThemeMode.system;
  bool _restoreRecoveryRequired = false;
  bool _recovering = false;
  bool _appLocked = false;
  bool _onboardingDone = true;
  bool _showSplash = true;
  DateTime? _backgroundAt;
  final AppLockService _appLockService = AppLockService();

  @override
  void initState() {
    super.initState();
    _restoreRecoveryRequired = widget.initialRestoreRecoveryRequired;
    _appLocked = widget.initialAppLocked;
    _onboardingDone = widget.initialOnboardingDone;
    AppRouter.onboardingDone.value = _onboardingDone;
    AppRouter.onboardingDone.addListener(_onboardingStatusChanged);
    WidgetsBinding.instance.addObserver(this);
    if (_appLocked) {
      _appLockService.setTaskSwitcherProtection(true);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPreferences();
      if (_onboardingDone) {
        AppRouter.setInitialLocationForPreference();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppRouter.onboardingDone.removeListener(_onboardingStatusChanged);
    super.dispose();
  }

  void _onboardingStatusChanged() {
    if (!mounted) return;
    setState(() => _onboardingDone = AppRouter.onboardingDone.value);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      // System authentication prompts can temporarily make the app inactive.
      return;
    }
    if (state == AppLifecycleState.paused) {
      _backgroundAt = DateTime.now();
      return;
    }
    if (state == AppLifecycleState.resumed) {
      _checkBackgroundLock();
    }
  }

  Future<void> _checkBackgroundLock() async {
    if (!await _appLockService.isEnabled()) return;
    await _appLockService.setTaskSwitcherProtection(true);
    final backgroundAt = _backgroundAt;
    _backgroundAt = null;
    if (backgroundAt == null) return;
    final delay = await _appLockService.lockDelaySeconds();
    final elapsed = DateTime.now().difference(backgroundAt);
    if (delay == 0 || elapsed >= Duration(seconds: delay)) {
      if (mounted) setState(() => _appLocked = true);
    }
  }

  Future<void> _retryRestoreRecovery() async {
    setState(() => _recovering = true);
    try {
      await BackupService().recoverInterruptedRestore();
      setupServiceLocator();
      if (!mounted) return;
      setState(() {
        _restoreRecoveryRequired = false;
        _recovering = false;
      });
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Daftari restore recovery',
        ),
      );
      if (!mounted) return;
      setState(() => _recovering = false);
    }
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString('language_code');
      final themeName = prefs.getString('theme_mode');
      if (!mounted) return;
      setState(() {
        _locale = Locale(languageCode == 'en' ? 'en' : 'ar');
        _themeMode = switch (themeName) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        };
        DaftariApp.localeNotifier.value = _locale;
        DaftariApp.themeModeNotifier.value = _themeMode;
      });
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Daftari preferences',
          context: ErrorDescription('while loading saved app preferences'),
        ),
      );
    }
  }

  void _finishSplash() {
    if (!mounted || !_showSplash) return;
    setState(() => _showSplash = false);
  }

  MaterialApp _buildHomeApp({required Widget home}) {
    return MaterialApp(
      locale: _locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: home,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return _buildHomeApp(home: SplashScreen(onFinished: _finishSplash));
    }
    if (_restoreRecoveryRequired) {
      return _buildHomeApp(
        home: _RestoreRecoveryScreen(
          isRecovering: _recovering,
          onRetry: _retryRestoreRecovery,
        ),
      );
    }
    if (_appLocked && _onboardingDone) {
      return _buildHomeApp(
        home: AppMotion.fadeIn(
          AppLockScreen(onUnlocked: () => setState(() => _appLocked = false)),
        ),
      );
    }
    return ValueListenableBuilder<Locale>(
      valueListenable: DaftariApp.localeNotifier,
      builder: (context, locale, _) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: DaftariApp.themeModeNotifier,
          builder: (context, themeMode, _) {
            return MaterialApp.router(
              debugShowCheckedModeBanner: false,
              routerConfig: AppRouter.router,
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: themeMode,
            );
          },
        );
      },
    );
  }
}

class _RestoreRecoveryScreen extends StatelessWidget {
  const _RestoreRecoveryScreen({
    required this.isRecovering,
    required this.onRetry,
  });

  final bool isRecovering;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                localizations.restoreRecoveryRequired,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: isRecovering ? null : onRetry,
                child: isRecovering
                    ? const CircularProgressIndicator()
                    : Text(localizations.retry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
