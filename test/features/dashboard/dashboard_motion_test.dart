import 'package:daftari/app/localization/app_localizations.dart';
import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/core/di/service_locator.dart';
import 'package:daftari/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:daftari/features/dashboard/presentation/dashboard_screen.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/merchants/data/merchant_repository.dart';
import 'package:daftari/features/payments/data/payment_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daftari/core/domain/ledger_type.dart';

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
  });

  tearDown(() async {
    await getIt.reset();
    await database.close();
  });

  testWidgets(
    'net label changes owed, zero and credit without replaying entrance',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final merchant = await getIt<MerchantRepository>().create('Market', ledgerType: LedgerType.payable);
      await getIt<DebtRepository>().create(
        merchantId: merchant.id,
        amount: 100, ledgerType: LedgerType.payable);

      await tester.pumpWidget(_dashboardApp(disableAnimations: false));
      await tester.pumpAndSettle();

      Finder netLabel(String text) => find.descendant(
        of: find.byKey(const ValueKey('dashboard-net-label-switcher')),
        matching: find.text(text),
      );
      expect(netLabel('Due'), findsOneWidget);

      final dashboardContext = tester.element(find.byType(Scaffold).first);
      final cubit = dashboardContext.read<DashboardCubit>();
      final summaryFade = find.descendant(
        of: find.byKey(const ValueKey('dashboard-summary-entrance')),
        matching: find.byKey(const ValueKey('staggered-entrance-fade')),
      );
      expect(tester.widget<FadeTransition>(summaryFade).opacity.value, 1);

      await getIt<PaymentRepository>().create(
        merchantId: merchant.id,
        amount: 100, ledgerType: LedgerType.payable);
      await cubit.load();
      await tester.pump(const Duration(milliseconds: 100));
      expect(netLabel('Due'), findsOneWidget);
      expect(netLabel('No outstanding balance'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(netLabel('No outstanding balance'), findsOneWidget);

      await getIt<PaymentRepository>().create(
        merchantId: merchant.id,
        amount: 10, ledgerType: LedgerType.payable);
      await cubit.load();
      await tester.pumpAndSettle();
      expect(netLabel('Credit balance'), findsOneWidget);
      expect(tester.widget<FadeTransition>(summaryFade).opacity.value, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('recreates its data cubit after a database restore', (
    tester,
  ) async {
    await tester.pumpWidget(_dashboardApp(disableAnimations: true));
    await tester.pumpAndSettle();

    final oldCubit = tester
        .element(find.byType(Scaffold).first)
        .read<DashboardCubit>();
    databaseGeneration.value++;
    await tester.pumpAndSettle();

    final newCubit = tester
        .element(find.byType(Scaffold).first)
        .read<DashboardCubit>();
    expect(newCubit, isNot(same(oldCubit)));
    expect(tester.takeException(), isNull);
  });
}

Widget _dashboardApp({required bool disableAnimations}) {
  return MaterialApp(
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
        textScaler: const TextScaler.linear(1.5),
      ),
      child: child!,
    ),
    home: const DashboardScreen(),
  );
}
