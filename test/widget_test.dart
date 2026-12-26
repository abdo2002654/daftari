import 'package:daftari/app/app.dart';
import 'package:daftari/app/router/app_router.dart';
import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/core/di/service_locator.dart';
import 'package:daftari/core/widgets/pending_amount_indicator.dart';
import 'package:daftari/core/storage/receipt_service.dart';
import 'package:daftari/features/archive/data/archive_repository.dart';
import 'package:daftari/features/archive/data/archive_service.dart';
import 'package:daftari/features/backup/data/backup_service.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/merchants/data/merchant_repository.dart';
import 'package:daftari/features/payments/data/payment_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daftari/core/domain/ledger_type.dart';

Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 20 && finder.evaluate().isEmpty; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> dragUntilFound(WidgetTester tester, Finder finder) async {
  final scrollable = find.byType(Scrollable).first;
  for (var attempt = 0; attempt < 8 && finder.evaluate().isEmpty; attempt++) {
    await tester.drag(scrollable, const Offset(0, -400));
    await tester.pumpAndSettle();
  }
}

Future<void> openRenameMerchantDialog(
  WidgetTester tester, {
  required String merchantName,
}) async {
  AppRouter.router.go('/merchants');
  await tester.pumpWidget(const DaftariApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text(merchantName));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Rename merchant'));
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase database;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'language_code': 'en'});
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
  });

  tearDown(() async {
    await getIt.reset();
    await database.close();
  });

  testWidgets(
    'app opens the dashboard instead of remaining on startup spinner',
    (tester) async {
      await tester.pumpWidget(const DaftariApp());
      expect(find.byKey(const ValueKey('app-splash-screen')), findsOneWidget);
      expect(find.byKey(const ValueKey('app-splash-logo')), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('app-splash-screen')), findsNothing);
      expect(find.text('Daftari'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Merchants · 0'), findsOneWidget);
    },
  );

  testWidgets('dashboard remains usable at narrow mobile width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DaftariApp());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await dragUntilFound(tester, find.text('Add debt'));
    expect(find.text('Add debt'), findsOneWidget);
    expect(find.text('Add payment'), findsOneWidget);
  });

  testWidgets('dashboard remains usable on a wide screen', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DaftariApp());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Merchants · 0'), findsOneWidget);
  });

  testWidgets('dashboard remains usable with RTL and large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({'language_code': 'ar'});

    await tester.pumpWidget(const DaftariApp());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('دفتري'), findsOneWidget);
  });

  testWidgets('dashboard shows a neutral label when the net balance is zero', (
    tester,
  ) async {
    await tester.pumpWidget(const DaftariApp());
    await tester.pumpAndSettle();

    expect(find.text('No outstanding balance'), findsOneWidget);
    expect(find.text('SDG 0'), findsNWidgets(3));
  });

  testWidgets('dashboard shows credit as a green absolute amount', (
    tester,
  ) async {
    final merchant = await getIt<MerchantRepository>().create('Credit Store', ledgerType: LedgerType.payable);
    await getIt<DebtRepository>().create(merchantId: merchant.id, amount: 100, ledgerType: LedgerType.payable);
    await getIt<PaymentRepository>().create(
      merchantId: merchant.id,
      amount: 150, ledgerType: LedgerType.payable);

    await tester.pumpWidget(const DaftariApp());
    await tester.pumpAndSettle();

    expect(find.text('Credit balance'), findsOneWidget);
    final amountStyle = tester.widget<AnimatedDefaultTextStyle>(
      find
          .ancestor(
            of: find.text('SDG 50').first,
            matching: find.byType(AnimatedDefaultTextStyle),
          )
          .first,
    );
    expect(amountStyle.style.color, const Color(0xFF059669));
  });

  testWidgets('pending amount indicators appear at each relevant location', (
    tester,
  ) async {
    final merchants = getIt<MerchantRepository>();
    final unknownMerchant = await merchants.create('Alert Merchant', ledgerType: LedgerType.payable);
    final regularMerchant = await merchants.create('Regular Merchant', ledgerType: LedgerType.payable);
    await getIt<DebtRepository>().create(
      merchantId: unknownMerchant.id,
      amount: 0,
      description: 'Amount pending', ledgerType: LedgerType.payable);
    await getIt<DebtRepository>().create(
      merchantId: regularMerchant.id,
      amount: 20, ledgerType: LedgerType.payable);

    await tester.pumpWidget(const DaftariApp());
    await tester.pumpAndSettle();

    await dragUntilFound(tester, find.text('Amount not set'));
    expect(find.byType(PendingAmountIndicator), findsNWidgets(2));
    await tester.tap(find.text('Merchants · 2'));
    await tester.pumpAndSettle();

    expect(find.byType(PendingAmountIndicator), findsOneWidget);
    await tester.tap(find.text('Alert Merchant'));
    await tester.pumpAndSettle();

    expect(find.byType(PendingAmountIndicator), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('backup reminder can be dismissed', (tester) async {
    await tester.pumpWidget(const DaftariApp());
    await tester.pumpAndSettle();
    expect(find.byType(MaterialBanner), findsOneWidget);

    await tester.tap(find.byTooltip('Dismiss'));
    await tester.pumpAndSettle();
    expect(find.byType(MaterialBanner), findsNothing);
  });

  testWidgets('recent debt and payment open their transaction details', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final merchantRepository = getIt<MerchantRepository>();
    final debtMerchant = await merchantRepository.create('Debt Store', ledgerType: LedgerType.payable);
    final paymentMerchant = await merchantRepository.create('Payment Store', ledgerType: LedgerType.payable);
    await getIt<DebtRepository>().create(
      merchantId: debtMerchant.id,
      amount: 100,
      description: 'Stock purchase', ledgerType: LedgerType.payable);
    await getIt<PaymentRepository>().create(
      merchantId: paymentMerchant.id,
      amount: 30,
      description: 'Paid in cash', ledgerType: LedgerType.payable);

    await tester.pumpWidget(const DaftariApp());
    await tester.pumpAndSettle();

    await dragUntilFound(tester, find.textContaining('Paid in cash'));
    await tester.ensureVisible(find.textContaining('Paid in cash'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Paid in cash'));
    await tester.pumpAndSettle();
    expect(find.text('Payment'), findsOneWidget);
    expect(find.text('-SDG 30'), findsOneWidget);
    expect(find.text('Paid in cash'), findsOneWidget);
    expect(
      find.byKey(const Key('transaction-detail-illustration')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('transaction-detail-label')), findsOneWidget);
    expect(find.byKey(const Key('transaction-detail-table')), findsOneWidget);
    expect(find.byTooltip('Delete'), findsOneWidget);
    expect(find.byTooltip('Edit transaction'), findsOneWidget);

    final illustrationCenter = tester
        .getCenter(find.byKey(const Key('transaction-detail-illustration')))
        .dx;
    final labelCenter = tester
        .getCenter(find.byKey(const Key('transaction-detail-label')))
        .dx;
    final tableCenter = tester
        .getCenter(find.byKey(const Key('transaction-detail-table')))
        .dx;
    expect(illustrationCenter, closeTo(400, 1));
    expect(labelCenter, closeTo(400, 1));
    expect(tableCenter, closeTo(400, 1));
    expect(
      tester
          .getTopLeft(find.byKey(const Key('transaction-detail-illustration')))
          .dy,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('transaction-detail-label'))).dy,
      ),
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('transaction-detail-label'))).dy,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('transaction-detail-table'))).dy,
      ),
    );

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this payment?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Payment'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(await getIt<PaymentRepository>().getAll(ledgerType: LedgerType.payable), isEmpty);

    await dragUntilFound(tester, find.textContaining('Stock purchase'));
    await tester.ensureVisible(find.textContaining('Stock purchase'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Stock purchase'));
    await tester.pumpAndSettle();
    expect(find.text('Debt'), findsOneWidget);
    expect(find.text('+SDG 100'), findsOneWidget);
    expect(find.text('Stock purchase'), findsOneWidget);
    expect(
      find.byKey(const Key('transaction-detail-illustration')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Edit transaction'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('debt-amount-field')), '125');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('+SDG 125'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('SDG 125'), findsWidgets);

    await dragUntilFound(tester, find.textContaining('Stock purchase'));
    await tester.ensureVisible(find.textContaining('Stock purchase'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Stock purchase'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this debt?'), findsOneWidget);
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(await getIt<DebtRepository>().getAll(ledgerType: LedgerType.payable), isEmpty);
  });

  testWidgets('dashboard debt total opens only merchants with a due balance', (
    tester,
  ) async {
    final merchants = getIt<MerchantRepository>();
    final dueMerchant = await merchants.create('Due Store', ledgerType: LedgerType.payable);
    final settledMerchant = await merchants.create('Settled Store', ledgerType: LedgerType.payable);
    final partialMerchant = await merchants.create('Partial Store', ledgerType: LedgerType.payable);
    final creditMerchant = await merchants.create('Credit Store', ledgerType: LedgerType.payable);
    final debts = getIt<DebtRepository>();
    final payments = getIt<PaymentRepository>();

    await debts.create(merchantId: dueMerchant.id, amount: 80, ledgerType: LedgerType.payable);
    await debts.create(merchantId: settledMerchant.id, amount: 50, ledgerType: LedgerType.payable);
    await payments.create(merchantId: settledMerchant.id, amount: 50, ledgerType: LedgerType.payable);
    await debts.create(merchantId: partialMerchant.id, amount: 100, ledgerType: LedgerType.payable);
    await payments.create(merchantId: partialMerchant.id, amount: 25, ledgerType: LedgerType.payable);
    await debts.create(merchantId: creditMerchant.id, amount: 100, ledgerType: LedgerType.payable);
    await payments.create(merchantId: creditMerchant.id, amount: 130, ledgerType: LedgerType.payable);

    await tester.pumpWidget(const DaftariApp());
    await tester.pumpAndSettle();
    expect(find.text('SDG 155'), findsOneWidget);
    expect(find.text('SDG 30'), findsOneWidget);
    expect(find.text('SDG 125'), findsOneWidget);
    await tester.tap(find.text('Total debts'));
    await tester.pumpAndSettle();

    expect(find.text('Due Store'), findsOneWidget);
    expect(find.text('Partial Store'), findsOneWidget);
    expect(find.text('Settled Store'), findsNothing);
    expect(find.text('Credit Store'), findsNothing);

    await tester.tap(find.text('Due Store'));
    await tester.pumpAndSettle();
    expect(find.text('Merchant details'), findsOneWidget);
    expect(find.text('SDG 80'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('dashboard payment total opens merchants who owe me', (
    tester,
  ) async {
    final merchant = await getIt<MerchantRepository>().create(
      'Payment History Store', ledgerType: LedgerType.payable);
    await getIt<PaymentRepository>().create(
      merchantId: merchant.id,
      amount: 45,
      description: 'Payment receipt', ledgerType: LedgerType.payable);
    expect(
      (await getIt<PaymentRepository>().getAll(ledgerType: LedgerType.payable)).single.receiptPath,
      isNull,
    );

    await tester.pumpWidget(const DaftariApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Total payments'));
    await tester.pumpAndSettle();

    expect(find.text('Owed to you'), findsOneWidget);
    expect(find.text('SDG 45'), findsOneWidget);
    expect(find.text('Credit balance'), findsOneWidget);
    await tester.tap(find.text('Payment History Store'));
    await tester.pumpAndSettle();
    expect(find.text('Merchant details'), findsOneWidget);
    expect(find.text('SDG 45'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Payments'));
    await tester.pumpAndSettle();
    expect(find.text('Payments'), findsOneWidget);
    expect(find.text('Payment History Store'), findsOneWidget);
    expect(find.textContaining('Payment receipt'), findsOneWidget);
    expect(find.byTooltip('Add receipt'), findsOneWidget);
    await tester.tap(find.byTooltip('Add receipt'));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Payment History Store'));
    await tester.pumpAndSettle();

    expect(find.text('Payment'), findsOneWidget);
    expect(find.text('-SDG 45'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('matching merchant is reused without a confirmation dialog', (
    tester,
  ) async {
    final merchant = await getIt<MerchantRepository>().create('Existing Store', ledgerType: LedgerType.payable);

    await tester.pumpWidget(const DaftariApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add debt'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('debt-merchant-name-field')),
      ' existing   store ',
    );
    await tester.enterText(find.byKey(const Key('debt-amount-field')), '5');
    await tester.pump();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('debt-amount-field')))
          .controller!
          .text,
      '5',
    );
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
      isNotNull,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final debt = (await getIt<DebtRepository>().getAll(ledgerType: LedgerType.payable)).single;
    expect(debt.merchantId, merchant.id);
    expect(await getIt<MerchantRepository>().getAll(ledgerType: LedgerType.payable), hasLength(1));
  });

  testWidgets('merchant payment without a receipt can open edit', (
    tester,
  ) async {
    final merchant = await getIt<MerchantRepository>().create(
      'Merchant Receipt Store', ledgerType: LedgerType.payable);
    await getIt<PaymentRepository>().create(
      merchantId: merchant.id,
      amount: 25, ledgerType: LedgerType.payable);

    await tester.pumpWidget(const DaftariApp());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Merchants · 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Merchant Receipt Store'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Add receipt'), findsOneWidget);
    await tester.tap(find.byTooltip('Add receipt'));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets(
    'unknown debt needs a description and stays in notifications until priced',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const DaftariApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add debt'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('debt-merchant-name-field')),
        'Unknown Price Store',
      );
      await tester.enterText(find.byKey(const Key('debt-amount-field')), '');
      await tester.pump();

      expect(
        find.text(
          'Enter an amount or add a description when the amount is unknown',
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
        isNull,
      );

      await tester.enterText(
        find.byKey(const Key('debt-description-field')),
        'Amount not known yet',
      );
      await tester.pump();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
        isNotNull,
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect((await getIt<DebtRepository>().getAll(ledgerType: LedgerType.payable)).single.amount, 0);
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();
      expect(find.text('Amount not known yet'), findsOneWidget);
      expect(find.text('Set amount'), findsOneWidget);

      await tester.tapAt(const Offset(400, 100));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byTooltip('Notifications'), findsOneWidget);

      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();
      expect(find.text('Amount not known yet'), findsOneWidget);
      await tester.tap(find.text('Set amount'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('debt-amount-field')), '١٠');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect((await getIt<DebtRepository>().getAll(ledgerType: LedgerType.payable)).single.amount, 10);
      expect(find.text('Amount not known yet'), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
    },
  );

  testWidgets('dashboard and merchant detail refresh after saving records', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DaftariApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add debt'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('debt-merchant-name-field')),
      'Refresh Store',
    );
    await tester.enterText(find.byKey(const Key('debt-amount-field')), '100');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    await pumpUntilFound(tester, find.text('SDG 100'));
    expect(find.text('SDG 100'), findsNWidgets(4));

    await tester.tap(find.text('Add payment'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('payment-merchant-name-field')),
      'Refresh Store',
    );
    await tester.enterText(find.byKey(const Key('payment-amount-field')), '30');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Refresh Store'),
      ),
    );
    await tester.pumpAndSettle();

    await pumpUntilFound(tester, find.text('SDG 70'));
    expect(find.text('SDG 70'), findsNWidgets(3));
    expect(find.text('SDG 100'), findsOneWidget);
    expect(find.text('SDG 30'), findsOneWidget);

    await tester.tap(find.widgetWithText(ListTile, 'Merchants · 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Refresh Store'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add debt'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('debt-amount-field')), '10');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Balance after transaction: SDG 80'),
      findsOneWidget,
    );
    expect(find.text('+SDG 10'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('SDG 80'), findsOneWidget);

    await tester.tap(find.text('Refresh Store'));
    await tester.pumpAndSettle();
    final addedDebtTile = find.ancestor(
      of: find.text('+SDG 10'),
      matching: find.byType(Card),
    );
    await tester.tap(
      find.descendant(of: addedDebtTile, matching: find.byTooltip('Edit')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('debt-amount-field')), '20');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Balance after transaction: SDG 90'),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('SDG 90'), findsOneWidget);

    await tester.tap(find.text('Refresh Store'));
    await tester.pumpAndSettle();
    final paymentTile = find.ancestor(
      of: find.text('-SDG 30'),
      matching: find.byType(Card),
    );
    await tester.tap(
      find.descendant(of: paymentTile, matching: find.byTooltip('Delete')),
    );
    await tester.pumpAndSettle();
    final confirmDialog = find.byType(AlertDialog);
    expect(
      find.descendant(of: confirmDialog, matching: find.text('Payment')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: confirmDialog, matching: find.text('Amount: SDG 30')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: confirmDialog,
        matching: find.textContaining('Transaction date:'),
      ),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Balance after transaction: SDG 120'),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('SDG 120'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('SDG 120'), findsWidgets);
  });

  testWidgets('settlement archive is confirmed and undo restores its prefix', (
    tester,
  ) async {
    final merchant = await getIt<MerchantRepository>().create('Archive Store', ledgerType: LedgerType.payable);
    await getIt<DebtRepository>().create(
      merchantId: merchant.id,
      amount: 100,
      transactionDate: DateTime(2020, 12, 1), ledgerType: LedgerType.payable);
    final partialPayment = await getIt<PaymentRepository>().create(
      merchantId: merchant.id,
      amount: 40,
      transactionDate: DateTime(2020, 12, 2), ledgerType: LedgerType.payable);
    final settlingPayment = await getIt<PaymentRepository>().create(
      merchantId: merchant.id,
      amount: 60,
      transactionDate: DateTime(2020, 12, 3), ledgerType: LedgerType.payable);
    final laterDebt = await getIt<DebtRepository>().create(
      merchantId: merchant.id,
      amount: 10,
      transactionDate: DateTime(2020, 12, 4), ledgerType: LedgerType.payable);

    AppRouter.router.go('/merchants/${merchant.id}');
    await tester.pumpWidget(const DaftariApp());
    await tester.pumpAndSettle();
    await dragUntilFound(tester, find.text('Archive settled account'));

    expect(find.text('Archive settled account'), findsOneWidget);
    expect(find.text('Settled'), findsOneWidget);
    await tester.tap(find.text('Archive settled account'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Archive settled account'),
      ),
      findsOneWidget,
    );
    expect(find.text('Debts to archive: 1'), findsOneWidget);
    expect(find.text('Payments to archive: 2'), findsOneWidget);
    expect(
      find.text('Transactions after this payment will stay active.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await getIt<ArchiveRepository>().batchCount(ledgerType: LedgerType.payable), 0);

    await tester.tap(find.text('Archive settled account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive').last);
    await tester.pumpAndSettle();

    expect(find.text('Account archived'), findsOneWidget);
    expect(await getIt<ArchiveRepository>().batchCount(ledgerType: LedgerType.payable), 1);
    expect(
      (await getIt<DebtRepository>().forMerchant(merchant.id, ledgerType: LedgerType.payable)).single.id,
      laterDebt.id,
    );
    expect(await getIt<PaymentRepository>().forMerchant(merchant.id, ledgerType: LedgerType.payable), isEmpty);
    expect(await getIt<MerchantRepository>().balanceFor(merchant.id, ledgerType: LedgerType.payable), 10);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(await getIt<ArchiveRepository>().batchCount(ledgerType: LedgerType.payable), 0);
    expect(
      (await getIt<DebtRepository>().forMerchant(
        merchant.id, ledgerType: LedgerType.payable)).map((debt) => debt.id),
      containsAll([laterDebt.id]),
    );
    expect(
      (await getIt<PaymentRepository>().forMerchant(
        merchant.id, ledgerType: LedgerType.payable)).map((payment) => payment.id),
      containsAll([partialPayment.id, settlingPayment.id]),
    );
    expect(await getIt<MerchantRepository>().balanceFor(merchant.id, ledgerType: LedgerType.payable), 10);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rename merchant cancel reports no widget exception', (
    tester,
  ) async {
    final merchant = await getIt<MerchantRepository>().create('Rename Store', ledgerType: LedgerType.payable);

    await openRenameMerchantDialog(tester, merchantName: merchant.name);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('rename merchant dialog dismisses when tapping outside', (
    tester,
  ) async {
    final merchant = await getIt<MerchantRepository>().create('Outside Store', ledgerType: LedgerType.payable);
    await openRenameMerchantDialog(tester, merchantName: merchant.name);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('rename merchant dialog dismisses with system back', (
    tester,
  ) async {
    final merchant = await getIt<MerchantRepository>().create('Back Store', ledgerType: LedgerType.payable);
    await openRenameMerchantDialog(tester, merchantName: merchant.name);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'rename merchant keeps the old name after editing and cancelling',
    (tester) async {
      final merchant = await getIt<MerchantRepository>().create(
        'Unchanged Store', ledgerType: LedgerType.payable);
      await openRenameMerchantDialog(tester, merchantName: merchant.name);
      await tester.enterText(
        find.byKey(const Key('rename-merchant-field')),
        'Changed Store',
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(
        (await getIt<MerchantRepository>().getAll(ledgerType: LedgerType.payable)).single.name,
        'Unchanged Store',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
