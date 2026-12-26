import 'package:daftari/app/localization/app_localizations.dart';
import 'package:daftari/app/theme/app_theme.dart';
import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/core/di/service_locator.dart';
import 'package:daftari/core/storage/receipt_service.dart';
import 'package:daftari/features/archive/data/archive_repository.dart';
import 'package:daftari/features/archive/data/archive_service.dart';
import 'package:daftari/features/archive/presentation/archive_batch_screen.dart';
import 'package:daftari/features/archive/presentation/archive_screen.dart';
import 'package:daftari/features/backup/data/backup_service.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/merchants/data/merchant_repository.dart';
import 'package:daftari/features/payments/data/payment_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daftari/features/settings/presentation/settings_screen.dart';
import 'package:daftari/core/domain/ledger_type.dart';

void main() {
  late AppDatabase database;
  late MerchantRepository merchants;
  late DebtRepository debts;
  late PaymentRepository payments;
  late ArchiveRepository archive;

  setUp(() async {
    await getIt.reset();
    database = AppDatabase(NativeDatabase.memory());
    merchants = MerchantRepository(database);
    debts = DebtRepository(database);
    payments = PaymentRepository(database);
    archive = ArchiveRepository(database);
    getIt.registerSingleton<AppDatabase>(database);
    getIt.registerSingleton<MerchantRepository>(merchants);
    getIt.registerSingleton<DebtRepository>(debts);
    getIt.registerSingleton<PaymentRepository>(payments);
    getIt.registerSingleton<ArchiveRepository>(archive);
    getIt.registerSingleton<ArchiveService>(
      ArchiveService(
        repository: archive,
        backupService: BackupService(),
        paymentRepository: payments,
        receiptService: ReceiptService(),
      ),
    );
  });

  tearDown(() async {
    await getIt.reset();
    await database.close();
  });

  testWidgets('archive list searches merchants with the Arabic normalizer', (
    tester,
  ) async {
    final merchant = await _createSettledMerchant(
      merchants,
      debts,
      payments,
      archive,
      name: 'مُتجر النور',
      amount: 40,
    );
    await _createSettledMerchant(
      merchants,
      debts,
      payments,
      archive,
      name: 'Other Archive Store',
      amount: 20,
    );
    await _pump(tester, const ArchiveScreen());

    expect(find.text(merchant.name), findsOneWidget);
    expect(find.text('Other Archive Store'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'متجر النور');
    await tester.pumpAndSettle();

    expect(find.text(merchant.name), findsOneWidget);
    expect(find.text('Other Archive Store'), findsNothing);
    expect(find.textContaining('إجمالي المبلغ المسدد'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('archive detail is read-only and fits RTL at 1.5x scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final merchant = await _createSettledMerchant(
      merchants,
      debts,
      payments,
      archive,
      name: 'تاجر الاختبار',
      amount: 75,
      note: 'ملاحظة محفوظة في سجل الأرشيف',
    );
    final groups = await archive.batchesGroupedByMerchant(ledgerType: LedgerType.payable);
    final batchId = groups.single.batches.single.batch.id;

    await _pump(tester, ArchiveBatchScreen(batchId: batchId));
    await tester.pumpAndSettle();

    expect(find.text(merchant.name), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();

    expect(find.text('ملاحظة محفوظة في سجل الأرشيف'), findsNWidgets(2));
    expect(find.text('استعادة'), findsOneWidget);
    expect(find.text('حذف نهائي'), findsOneWidget);
    expect(find.text('تعديل'), findsNothing);
    expect(find.text('حذف'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings shows archive batch count and opens the archive', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await _createSettledMerchant(
      merchants,
      debts,
      payments,
      archive,
      name: 'Settings Archive Store',
      amount: 25,
    );
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (context, state) => const SettingsScreen()),
        GoRoute(
          path: '/settings/archive',
          builder: (context, state) => const ArchiveScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.dark(),
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    final badge = find.byType(Badge);
    expect(badge, findsOneWidget);
    expect(
      find.descendant(of: badge, matching: find.text('1')),
      findsOneWidget,
    );
    await tester.tap(find.text('الأرشيف'));
    await tester.pumpAndSettle();
    expect(find.text('Settings Archive Store'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pump(WidgetTester tester, Widget home) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.dark(),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

Future<Merchant> _createSettledMerchant(
  MerchantRepository merchants,
  DebtRepository debts,
  PaymentRepository payments,
  ArchiveRepository archive, {
  required String name,
  required int amount,
  String? note,
}) async {
  final merchant = await merchants.create(name, ledgerType: LedgerType.payable);
  await debts.create(
    merchantId: merchant.id,
    amount: amount,
    description: note,
    transactionDate: DateTime(2020, 11, 1), ledgerType: LedgerType.payable);
  final payment = await payments.create(
    merchantId: merchant.id,
    amount: amount,
    description: note,
    transactionDate: DateTime(2020, 11, 2), ledgerType: LedgerType.payable);
  final preview = await archive.previewSettlement(
    merchantId: merchant.id,
    paymentId: payment.id, ledgerType: LedgerType.payable);
  await archive.archiveSettlement(preview!, ledgerType: LedgerType.payable);
  return merchant;
}
