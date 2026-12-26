import 'dart:async';

import 'package:daftari/app/localization/app_localizations.dart';
import 'package:daftari/app/theme/app_theme.dart';
import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/core/di/service_locator.dart';
import 'package:daftari/core/utils/money.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/debts/domain/debt_item.dart';
import 'package:daftari/features/merchants/data/merchant_repository.dart';
import 'package:daftari/features/payments/data/payment_repository.dart';
import 'package:daftari/features/transactions/data/transaction_pdf_builder.dart';
import 'package:daftari/features/transactions/presentation/transaction_detail_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daftari/core/domain/ledger_type.dart';

class _PendingPdfBuilder extends TransactionPdfBuilder {
  _PendingPdfBuilder(this.completer);

  final Completer<void> completer;

  @override
  Future<void> shareTransaction({
    required TransactionPdfData transaction,
    required Locale locale,
    required AppLocalizations l10n,
  }) {
    return completer.future;
  }
}

void main() {
  late AppDatabase database;
  late MerchantRepository merchants;
  late DebtRepository debts;
  late PaymentRepository payments;

  setUp(() async {
    await getIt.reset();
    database = AppDatabase(NativeDatabase.memory());
    merchants = MerchantRepository(database);
    debts = DebtRepository(database);
    payments = PaymentRepository(database);
    getIt.registerSingleton<MerchantRepository>(merchants);
    getIt.registerSingleton<DebtRepository>(debts);
    getIt.registerSingleton<PaymentRepository>(payments);
  });

  tearDown(() async {
    await getIt.reset();
    await database.close();
  });

  testWidgets('debt detail shows its amount, date, note, and item total', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final merchant = await merchants.create(
      'مقهى Coffee',
      ledgerType: LedgerType.payable,
    );
    final debt = await debts.create(
      merchantId: merchant.id,
      amount: 833,
      description: 'ملاحظة',
      transactionDate: DateTime(2026, 3, 4),
      items: const [
        DebtItemInput(name: 'قهوة Coffee', quantityMilli: 2500, unitPrice: 333),
      ],
      ledgerType: LedgerType.payable,
    );
    await tester.pumpWidget(
      _app(debt.id, isDebt: true, locale: const Locale('ar')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('transaction-detail-summary-card')),
      findsOneWidget,
    );
    expect(find.text('مقهى Coffee'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const Key('transaction-detail-amount')))
          .data,
      Money.format(833),
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('transaction-detail-date')))
          .data,
      isNotEmpty,
    );
    expect(find.text('دين'), findsOneWidget);
    expect(find.text('ملاحظة'), findsOneWidget);
    expect(
      find.byKey(const Key('transaction-detail-items-table')),
      findsOneWidget,
    );
    expect(find.text('قهوة Coffee'), findsOneWidget);
    expect(find.text('2.5'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const Key('transaction-detail-items-total')))
          .data,
      Money.format(833),
    );
    expect(find.textContaining('الرصيد بعد المعاملة'), findsNothing);
    expect(find.textContaining('صافي الحساب'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('payment detail shows its own amount and no items table', (
    tester,
  ) async {
    final merchant = await merchants.create(
      'Payment Store',
      ledgerType: LedgerType.payable,
    );
    final payment = await payments.create(
      merchantId: merchant.id,
      amount: 250,
      description: 'Paid in cash',
      transactionDate: DateTime(2026, 3, 5),
      ledgerType: LedgerType.payable,
    );
    await tester.pumpWidget(
      _app(payment.id, isDebt: false, locale: const Locale('en')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Payment Store'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const Key('transaction-detail-amount')))
          .data,
      Money.format(250),
    );
    expect(find.text('Payment'), findsOneWidget);
    expect(find.text('Paid in cash'), findsOneWidget);
    expect(
      find.byKey(const Key('transaction-detail-items-table')),
      findsNothing,
    );
    expect(find.textContaining('Balance after transaction'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('receivable transaction derives its ledger and label', (
    tester,
  ) async {
    final merchant = await merchants.create(
      'Receivable Customer',
      ledgerType: LedgerType.receivable,
    );
    final debt = await debts.create(
      merchantId: merchant.id,
      amount: 500,
      description: 'Credit',
      ledgerType: LedgerType.receivable,
    );

    await tester.pumpWidget(
      _app(debt.id, isDebt: true, locale: const Locale('ar')),
    );
    await tester.pumpAndSettle();

    expect(find.text('بيع بالآجل'), findsOneWidget);
    expect(find.text('Receivable Customer'), findsOneWidget);
  });

  testWidgets('archived detail is read-only and sharing shows progress', (
    tester,
  ) async {
    final merchant = await merchants.create(
      'Archived Store',
      ledgerType: LedgerType.payable,
    );
    final debt = await debts.create(
      merchantId: merchant.id,
      amount: 50,
      items: const [
        DebtItemInput(name: 'Tea', quantityMilli: 1000, unitPrice: 50),
      ],
      ledgerType: LedgerType.payable,
    );
    await (database.update(database.debts)
          ..where((table) => table.id.equals(debt.id)))
        .write(const DebtsCompanion(archivedAt: Value('archived')));
    final sharePending = Completer<void>();
    await tester.pumpWidget(
      _app(
        debt.id,
        isDebt: true,
        locale: const Locale('ar'),
        pdfBuilder: _PendingPdfBuilder(sharePending),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('مشاركة'), findsOneWidget);
    expect(find.byTooltip('تعديل العملية'), findsNothing);
    expect(find.byTooltip('حذف'), findsNothing);
    await tester.tap(find.byTooltip('مشاركة'));
    await tester.pump();
    final shareButton = find.ancestor(
      of: find.byTooltip('مشاركة'),
      matching: find.byType(IconButton),
    );
    expect(tester.widget<IconButton>(shareButton.first).onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    sharePending.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

Widget _app(
  int transactionId, {
  required bool isDebt,
  required Locale locale,
  TransactionPdfBuilder pdfBuilder = const TransactionPdfBuilder(),
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: AppTheme.light(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: const TextScaler.linear(1.5)),
      child: child!,
    ),
    home: TransactionDetailScreen(
      transactionId: transactionId,
      isDebt: isDebt,
      pdfBuilder: pdfBuilder,
    ),
  );
}
