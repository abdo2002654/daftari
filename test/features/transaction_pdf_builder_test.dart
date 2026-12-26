import 'package:daftari/app/localization/app_localizations.dart';
import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/core/utils/date_only.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/debts/domain/debt_item.dart';
import 'package:daftari/features/transactions/data/transaction_pdf_builder.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daftari/core/domain/ledger_type.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('builds multi-page Arabic and English PDFs for 50 long-name items', () async {
    final merchant = await database
        .into(database.merchants)
        .insertReturning(
          MerchantsCompanion.insert(
            name: 'متجر Mixed Merchant',
            normalizedName: 'متجر mixed merchant',
            createdAt: DateTime.now().toUtc().toIso8601String(),
          ),
        );
    final itemName = 'Mixed Product ${'اسم طويل ' * 4}'.trim();
    final items = List.generate(
      maximumDebtItemCount,
      (index) => DebtItemInput(
        name: '$itemName $index',
        quantityMilli: 19999,
        unitPrice: 1000000000000,
      ),
    );
    final amount = DebtItemCalculator.total(items);
    final debt = await DebtRepository(database).create(
      merchantId: merchant.id,
      amount: amount,
      transactionDate: DateTime(2026, 12, 20),
      description: 'ملاحظة mixed English',
      items: items, ledgerType: LedgerType.payable);
    final rows = await DebtRepository(database).getItemsForDebt(debt.id);
    final builder = const TransactionPdfBuilder();
    final arabic = await builder.buildPdf(
      transaction: TransactionPdfData(
        merchantName: merchant.name,
        transactionDate: debt.transactionDate,
        isDebt: true,
        amount: debt.amount,
        description: debt.description,
        items: rows,
      ),
      locale: const Locale('ar'),
      l10n: await AppLocalizations.delegate.load(const Locale('ar')),
    );
    final english = await builder.buildPdf(
      transaction: TransactionPdfData(
        merchantName: merchant.name,
        transactionDate: debt.transactionDate,
        isDebt: true,
        amount: debt.amount,
        description: debt.description,
        items: rows,
      ),
      locale: const Locale('en'),
      l10n: await AppLocalizations.delegate.load(const Locale('en')),
    );

    expect(amount, 999950000000000);
    expect(String.fromCharCodes(arabic.take(4)), '%PDF');
    expect(String.fromCharCodes(english.take(4)), '%PDF');
    expect(arabic.length, greaterThan(3000));
    expect(english.length, greaterThan(3000));
  });

  test('builds debt without items and payment PDFs using transaction amounts', () async {
    final builder = const TransactionPdfBuilder();
    final locale = const Locale('en');
    final l10n = await AppLocalizations.delegate.load(locale);
    final debtPdf = await builder.buildPdf(
      transaction: TransactionPdfData(
        merchantName: 'No Items Store',
        transactionDate: DateOnly.toStorage(DateTime(2026, 12, 20)),
        isDebt: true,
        amount: 999999999999999,
        description: null,
        items: const [],
      ),
      locale: locale,
      l10n: l10n,
    );
    final paymentPdf = await builder.buildPdf(
      transaction: TransactionPdfData(
        merchantName: 'Payment Store',
        transactionDate: DateOnly.toStorage(DateTime(2026, 12, 20)),
        isDebt: false,
        amount: 250,
        description: 'Paid',
        items: const [],
      ),
      locale: locale,
      l10n: l10n,
    );

    expect(String.fromCharCodes(debtPdf.take(4)), '%PDF');
    expect(String.fromCharCodes(paymentPdf.take(4)), '%PDF');
  });
}
