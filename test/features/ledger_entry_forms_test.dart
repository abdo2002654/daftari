import 'package:daftari/app/localization/app_localizations.dart';
import 'package:daftari/app/router/app_router.dart';
import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/core/di/service_locator.dart';
import 'package:daftari/core/domain/ledger_mismatch_exception.dart';
import 'package:daftari/core/domain/ledger_type.dart';
import 'package:daftari/core/utils/money.dart';
import 'package:daftari/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:daftari/features/dashboard/presentation/dashboard_screen.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/merchants/data/merchant_repository.dart';
import 'package:daftari/features/merchants/presentation/merchants_screen.dart';
import 'package:daftari/features/payments/data/payment_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase database;
  late MerchantRepository merchants;
  late DebtRepository debts;
  late PaymentRepository payments;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await getIt.reset();
    database = AppDatabase(NativeDatabase.memory());
    merchants = MerchantRepository(database);
    debts = DebtRepository(database);
    payments = PaymentRepository(database);
    getIt.registerSingleton<AppDatabase>(database);
    getIt.registerSingleton<MerchantRepository>(merchants);
    getIt.registerSingleton<DebtRepository>(debts);
    getIt.registerSingleton<PaymentRepository>(payments);
    AppRouter.onboardingDone.value = true;
    AppRouter.router.go('/');
  });

  tearDown(() async {
    await getIt.reset();
    await database.close();
  });

  testWidgets(
    'customer tab credit sale creates a receivable-only merchant and updates its dashboard',
    (tester) async {
      await _launch(tester, '/customers');
      await _addDebt(tester, name: 'Customer One', amount: 240);

      final customers = await merchants.getAll(
        ledgerType: LedgerType.receivable,
      );
      final payableMerchants = await merchants.getAll(
        ledgerType: LedgerType.payable,
      );
      expect(customers, hasLength(1));
      expect(payableMerchants, isEmpty);
      final customer = customers.single;
      expect(customer.name, 'Customer One');
      expect(customer.ledgerType, LedgerType.receivable.databaseName);
      expect(
        (await debts.getAll(ledgerType: LedgerType.receivable)).single.amount,
        240,
      );
      expect(await debts.getAll(ledgerType: LedgerType.payable), isEmpty);

      expect(_dashboardState(tester, LedgerType.receivable).totalDebts, 240);
      AppRouter.router.go('/merchants?ledger=receivable');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(MerchantsScreen),
          matching: find.text('Customer One'),
        ),
        findsOneWidget,
      );

      AppRouter.router.go('/merchants?ledger=payable');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(MerchantsScreen),
          matching: find.text('Customer One'),
        ),
        findsNothing,
      );
      AppRouter.router.go('/');
      await tester.pumpAndSettle();
      expect(_dashboardState(tester, LedgerType.payable).totalDebts, 0);
      expect(find.text(Money.format(240)), findsNothing);
    },
  );

  testWidgets('customer collection uses the receivable ledger', (tester) async {
    await _launch(tester, '/customers');
    await _addPayment(tester, name: 'Collected Customer', amount: 85);

    final customer = (await merchants.getAll(
      ledgerType: LedgerType.receivable,
    )).single;
    expect(customer.ledgerType, LedgerType.receivable.databaseName);
    expect(await merchants.getAll(ledgerType: LedgerType.payable), isEmpty);
    expect(
      (await payments.getAll(ledgerType: LedgerType.receivable)).single.amount,
      85,
    );
    expect(await payments.getAll(ledgerType: LedgerType.payable), isEmpty);
    expect(_dashboardState(tester, LedgerType.receivable).totalPayments, 85);
  });

  testWidgets('collection reuses a matching customer from its own ledger', (
    tester,
  ) async {
    final payable = await merchants.create(
      'Shared Customer',
      ledgerType: LedgerType.payable,
    );
    final customer = await merchants.create(
      'Shared Customer',
      ledgerType: LedgerType.receivable,
    );
    await _launch(tester, '/merchants/${customer.id}');
    await tester.tap(find.text('Add collection'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('payment-merchant-name-field')), findsNothing);
    expect(
      find.descendant(
        of: find.byType(AppBar).last,
        matching: find.text('Add collection'),
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('payment-amount-field')), '70');
    await tester.pump();
    await _submit(
      tester,
      const Key('payment-form-submit-button'),
      expectedLabel: 'Add collection',
    );

    expect((await merchants.getAll(ledgerType: LedgerType.receivable)), [
      customer,
    ]);
    expect(
      (await payments.getAll(
        ledgerType: LedgerType.receivable,
      )).single.merchantId,
      customer.id,
    );
    expect(await payments.getAll(ledgerType: LedgerType.payable), isEmpty);
    expect(payable.ledgerType, LedgerType.payable.databaseName);
  });

  testWidgets('same name entered in both tabs creates separate merchants', (
    tester,
  ) async {
    await _launch(tester, '/');
    await _addDebt(tester, name: 'Twin Ledger Shop', amount: 310);
    AppRouter.router.go('/customers');
    await tester.pumpAndSettle();
    await _addDebt(tester, name: 'Twin Ledger Shop', amount: 125);

    final payable = (await merchants.getAll(
      ledgerType: LedgerType.payable,
    )).single;
    final receivable = (await merchants.getAll(
      ledgerType: LedgerType.receivable,
    )).single;
    expect(payable.id, isNot(receivable.id));
    expect(payable.name, receivable.name);
    expect(_dashboardState(tester, LedgerType.receivable).totalDebts, 125);
    expect(
      (await debts.getAll(ledgerType: LedgerType.payable)).single.amount,
      310,
    );
    expect(
      (await debts.getAll(ledgerType: LedgerType.receivable)).single.amount,
      125,
    );
  });

  testWidgets(
    'payable debt and payment forms retain payable labels and ledger',
    (tester) async {
      await _launch(tester, '/');
      await _addDebt(tester, name: 'Payable Store', amount: 100);
      await _addPayment(tester, name: 'Payable Store', amount: 30);

      final merchant = (await merchants.getAll(
        ledgerType: LedgerType.payable,
      )).single;
      expect(
        await merchants.getAll(ledgerType: LedgerType.receivable),
        isEmpty,
      );
      expect(
        (await debts.getAll(ledgerType: LedgerType.payable)).single.merchantId,
        merchant.id,
      );
      expect(
        (await payments.getAll(
          ledgerType: LedgerType.payable,
        )).single.merchantId,
        merchant.id,
      );
      expect(_dashboardState(tester, LedgerType.payable).totalDebts, 70);
    },
  );

  test(
    'transaction repositories reject a merchant from the other ledger',
    () async {
      final payable = await merchants.create(
        'Payable',
        ledgerType: LedgerType.payable,
      );
      final receivable = await merchants.create(
        'Receivable',
        ledgerType: LedgerType.receivable,
      );

      await expectLater(
        debts.create(
          merchantId: payable.id,
          amount: 1,
          ledgerType: LedgerType.receivable,
        ),
        throwsA(isA<LedgerMismatchException>()),
      );
      await expectLater(
        payments.create(
          merchantId: receivable.id,
          amount: 1,
          ledgerType: LedgerType.payable,
        ),
        throwsA(isA<LedgerMismatchException>()),
      );
      expect(await debts.getAll(ledgerType: LedgerType.payable), isEmpty);
      expect(await payments.getAll(ledgerType: LedgerType.receivable), isEmpty);
    },
  );

  testWidgets('add-debt route without a ledger fails closed', (tester) async {
    await _launch(tester, '/debts/new');

    expect(find.text('Could not load records'), findsOneWidget);
    expect(find.byKey(const Key('debt-amount-field')), findsNothing);
    expect(await merchants.getAll(ledgerType: LedgerType.payable), isEmpty);
    expect(await merchants.getAll(ledgerType: LedgerType.receivable), isEmpty);
  });
}

Future<void> _launch(WidgetTester tester, String location) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  AppRouter.router.go(location);
  await tester.pumpWidget(
    MaterialApp.router(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: AppRouter.router,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _addDebt(
  WidgetTester tester, {
  required String name,
  required int amount,
}) async {
  final addLabel =
      AppRouter.router.routeInformationProvider.value.uri.path == '/customers'
      ? 'Add credit sale'
      : 'Add debt';
  await tester.ensureVisible(find.text(addLabel).first);
  await tester.tap(find.text(addLabel).first);
  await tester.pumpAndSettle();
  expect(
    find.descendant(
      of: find.byType(AppBar).last,
      matching: find.text(addLabel),
    ),
    findsOneWidget,
  );
  await tester.enterText(
    find.byKey(const Key('debt-merchant-name-field')),
    name,
  );
  await tester.enterText(find.byKey(const Key('debt-amount-field')), '$amount');
  await tester.pump();
  expect(
    tester
        .widget<TextField>(find.byKey(const Key('debt-amount-field')))
        .controller
        ?.text,
    '$amount',
  );
  expect(
    tester
        .widget<FilledButton>(find.byKey(const Key('debt-form-submit-button')))
        .onPressed,
    isNotNull,
  );
  await _submit(
    tester,
    const Key('debt-form-submit-button'),
    expectedLabel: addLabel,
  );
}

Future<void> _addPayment(
  WidgetTester tester, {
  required String name,
  required int amount,
}) async {
  final addLabel =
      AppRouter.router.routeInformationProvider.value.uri.path == '/customers'
      ? 'Add collection'
      : 'Add payment';
  await tester.ensureVisible(find.text(addLabel).first);
  await tester.tap(find.text(addLabel).first);
  await tester.pumpAndSettle();
  expect(
    find.descendant(
      of: find.byType(AppBar).last,
      matching: find.text(addLabel),
    ),
    findsOneWidget,
  );
  await tester.enterText(
    find.byKey(const Key('payment-merchant-name-field')),
    name,
  );
  await tester.enterText(
    find.byKey(const Key('payment-amount-field')),
    '$amount',
  );
  await tester.pump();
  expect(
    tester
        .widget<TextField>(find.byKey(const Key('payment-amount-field')))
        .controller
        ?.text,
    '$amount',
  );
  expect(
    tester
        .widget<FilledButton>(
          find.byKey(const Key('payment-form-submit-button')),
        )
        .onPressed,
    isNotNull,
  );
  await _submit(
    tester,
    const Key('payment-form-submit-button'),
    expectedLabel: addLabel,
  );
}

Future<void> _submit(
  WidgetTester tester,
  Key key, {
  required String expectedLabel,
}) async {
  final button = find.byKey(key);
  await tester.scrollUntilVisible(
    button,
    250,
    scrollable: find.byType(Scrollable).last,
  );
  expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
  expect(
    find.descendant(of: button, matching: find.text(expectedLabel)),
    findsOneWidget,
  );
  await tester.tap(button);
  await tester.pumpAndSettle();
}

DashboardState _dashboardState(WidgetTester tester, LedgerType ledgerType) {
  final scaffold = find.descendant(
    of: find.byType(DashboardScreen),
    matching: find.byType(Scaffold),
  );
  for (final element in scaffold.evaluate()) {
    final cubit = element.read<DashboardCubit>();
    if (cubit.ledgerType == ledgerType) return cubit.state;
  }
  throw StateError('Dashboard for ${ledgerType.name} was not mounted');
}
