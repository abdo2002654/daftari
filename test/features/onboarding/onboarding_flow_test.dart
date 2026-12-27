import 'package:daftari/app/app.dart';
import 'package:daftari/app/localization/app_localizations.dart';
import 'package:daftari/app/router/app_router.dart';
import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/core/di/service_locator.dart';
import 'package:daftari/core/storage/receipt_service.dart';
import 'package:daftari/features/app_lock/presentation/app_lock_screen.dart';
import 'package:daftari/features/archive/data/archive_repository.dart';
import 'package:daftari/features/archive/data/archive_service.dart';
import 'package:daftari/features/backup/data/backup_service.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/merchants/data/merchant_repository.dart';
import 'package:daftari/features/onboarding/data/onboarding_service.dart';
import 'package:daftari/features/onboarding/presentation/onboarding_screen.dart';
import 'package:daftari/features/payments/data/payment_repository.dart';
import 'package:daftari/features/settings/presentation/settings_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await getIt.reset();
    database = AppDatabase(NativeDatabase.memory());
    getIt.registerSingleton<AppDatabase>(database);
    getIt.registerSingleton(MerchantRepository(database));
    getIt.registerSingleton(DebtRepository(database));
    getIt.registerSingleton(PaymentRepository(database));
    getIt.registerSingleton(ArchiveRepository(database));
    getIt.registerSingleton(
      ArchiveService(
        repository: getIt<ArchiveRepository>(),
        backupService: BackupService(database: database),
        paymentRepository: getIt<PaymentRepository>(),
        receiptService: ReceiptService(),
      ),
    );
    AppRouter.onboardingDone.value = true;
    AppRouter.router.go('/');
  });

  tearDown(() async {
    await getIt.reset();
    await database.close();
  });

  Future<void> launchApp(
    WidgetTester tester, {
    required bool onboardingDone,
    required String languageCode,
    bool appLocked = false,
  }) async {
    SharedPreferences.setMockInitialValues({
      'language_code': languageCode,
      OnboardingService.onboardingDoneKey: onboardingDone,
    });
    AppRouter.onboardingDone.value = onboardingDone;
    AppRouter.router.go('/');
    await tester.pumpWidget(
      DaftariApp(
        initialOnboardingDone: onboardingDone,
        initialAppLocked: appLocked,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('English next, back, start and lock handoff work', (
    tester,
  ) async {
    await launchApp(
      tester,
      onboardingDone: false,
      languageCode: 'en',
      appLocked: true,
    );

    expect(find.text('Welcome to Daftari'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Debts and transfers'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Daftari'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Daftari'), findsOneWidget);

    for (var page = 0; page < 4; page++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Backups and tips'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(await OnboardingService().isDone(), isTrue);
    expect(find.byType(AppLockScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await launchApp(tester, onboardingDone: true, languageCode: 'en');
    expect(find.text('Welcome to Daftari'), findsNothing);
    expect(find.text('Merchants · 0'), findsOneWidget);
  });

  testWidgets('Arabic swiping and skip complete onboarding without overflow', (
    tester,
  ) async {
    await launchApp(tester, onboardingDone: false, languageCode: 'ar');

    expect(find.text('مرحباً بك في دفتري'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(240, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('الديون والتحويلات'), findsOneWidget);
    expect(find.text('السابق'), findsOneWidget);

    await tester.tap(find.text('السابق'));
    await tester.pumpAndSettle();
    expect(find.text('مرحباً بك في دفتري'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(240, 0), 1000);
    await tester.pumpAndSettle();
    await tester.tap(find.text('تخطي'));
    await tester.pumpAndSettle();

    expect(await OnboardingService().isDone(), isTrue);
    expect(find.text('دفتري'), findsOneWidget);
    expect(find.text('التجار · 0'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await launchApp(tester, onboardingDone: false, languageCode: 'ar');
    for (var page = 0; page < 4; page++) {
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
    }
    expect(find.text('ابدأ'), findsOneWidget);
    await tester.tap(find.text('ابدأ'));
    await tester.pumpAndSettle();

    expect(await OnboardingService().isDone(), isTrue);
    expect(find.text('دفتري'), findsOneWidget);
  });

  testWidgets('English skip completes onboarding', (tester) async {
    await launchApp(tester, onboardingDone: false, languageCode: 'en');

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(await OnboardingService().isDone(), isTrue);
    expect(find.text('Merchants · 0'), findsOneWidget);
  });

  testWidgets('onboarding opens the selected start tab', (tester) async {
    await launchApp(tester, onboardingDone: false, languageCode: 'en');

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customers'));
    await tester.pumpAndSettle();
    for (var page = 0; page < 2; page++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(
      AppRouter.router.routeInformationProvider.value.uri.path,
      '/customers',
    );
  });

  testWidgets('a completed onboarding route redirects to the dashboard', (
    tester,
  ) async {
    await launchApp(tester, onboardingDone: true, languageCode: 'en');
    AppRouter.router.go('/onboarding');
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Daftari'), findsNothing);
    expect(find.text('Merchants · 0'), findsOneWidget);
  });

  testWidgets('closing onboarding halfway leaves the flag unset', (
    tester,
  ) async {
    await launchApp(tester, onboardingDone: false, languageCode: 'en');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());

    expect(await OnboardingService().isDone(), isFalse);
  });

  testWidgets('settings reopens onboarding in replay mode and returns', (
    tester,
  ) async {
    await launchApp(tester, onboardingDone: true, languageCode: 'en');
    AppRouter.router.go('/settings');
    await tester.pumpAndSettle();

    final settingsScrollableAfterReturn = find
        .descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('User guide'),
      300,
      scrollable: settingsScrollableAfterReturn,
    );
    await tester.tap(find.text('User guide'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Daftari'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(await OnboardingService().isDone(), isTrue);

    final settingsScrollable = find
        .descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('User guide'),
      300,
      scrollable: settingsScrollable,
    );
    await tester.tap(find.text('User guide'));
    await tester.pumpAndSettle();
    for (var page = 0; page < 4; page++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(await OnboardingService().isDone(), isTrue);
  });

  testWidgets('replay mode does not modify an incomplete preference', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      OnboardingService.onboardingDoneKey: false,
    });
    final router = GoRouter(
      initialLocation: '/settings',
      routes: [
        GoRoute(
          path: '/settings',
          builder: (context, state) => Builder(
            builder: (context) => TextButton(
              onPressed: () => context.push<void>('/onboarding'),
              child: const Text('Settings'),
            ),
          ),
        ),
        GoRoute(
          path: '/onboarding',
          builder: (context, state) => const OnboardingScreen(replay: true),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(await OnboardingService().isDone(), isFalse);
  });

  testWidgets('onboarding fits a small screen at 1.5x text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await launchApp(tester, onboardingDone: false, languageCode: 'en');
    expect(tester.takeException(), isNull);

    for (var page = 0; page < 4; page++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Get started'), findsOneWidget);
  });
}
