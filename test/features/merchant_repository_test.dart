import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/core/domain/ledger_mismatch_exception.dart';
import 'package:daftari/features/archive/data/archive_repository.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/debts/domain/debt_item.dart';
import 'package:daftari/features/merchants/data/merchant_repository.dart';
import 'package:daftari/features/payments/data/payment_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daftari/core/domain/ledger_type.dart';

void main() {
  late AppDatabase database;
  late MerchantRepository merchants;
  late DebtRepository debts;
  late PaymentRepository payments;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    merchants = MerchantRepository(database);
    debts = DebtRepository(database);
    payments = PaymentRepository(database);
  });

  tearDown(() => database.close());

  test(
    'normalized names match suggestions without merging merchants',
    () async {
      final first = await merchants.create('  Omar   Store ', ledgerType: LedgerType.payable);
      final second = await merchants.create('Omar Store', ledgerType: LedgerType.payable);

      expect(second.id, isNot(first.id));
      expect(await merchants.findMatches('OMAR Store', ledgerType: LedgerType.payable), hasLength(2));
      expect(await merchants.getAll(ledgerType: LedgerType.payable), hasLength(2));
    },
  );

  test('merchant with debt cannot be deleted', () async {
    final merchant = await merchants.create('Omar Store', ledgerType: LedgerType.payable);
    await debts.create(
      merchantId: merchant.id,
      amount: 100,
      description: 'Test debt', ledgerType: LedgerType.payable);

    await expectLater(merchants.deleteIfUnused(merchant.id, ledgerType: LedgerType.payable), throwsStateError);
    expect(await merchants.getAll(ledgerType: LedgerType.payable), hasLength(1));
  });

  test('unused merchant can be deleted', () async {
    final merchant = await merchants.create('Unused Store', ledgerType: LedgerType.payable);
    await merchants.deleteIfUnused(merchant.id, ledgerType: LedgerType.payable);
    expect(await merchants.getAll(ledgerType: LedgerType.payable), isEmpty);
  });

  test('rename updates both merchant name and normalized name', () async {
    final merchant = await merchants.create('Old Name', ledgerType: LedgerType.payable);
    await merchants.rename(merchant.id, '  New   Name  ', ledgerType: LedgerType.payable);

    final renamed = (await merchants.getAll(ledgerType: LedgerType.payable)).single;
    expect(renamed.name, 'New Name');
    expect(renamed.normalizedName, 'new name');
  });

  test(
    'rename can match another merchant without merging their records',
    () async {
      final merchant = await merchants.create('Old Name', ledgerType: LedgerType.payable);
      final otherMerchant = await merchants.create('Existing Name', ledgerType: LedgerType.payable);
      final debt = await debts.create(merchantId: merchant.id, amount: 10, ledgerType: LedgerType.payable);
      final otherDebt = await debts.create(
        merchantId: otherMerchant.id,
        amount: 20, ledgerType: LedgerType.payable);

      await merchants.rename(merchant.id, '  Existing   Name ', ledgerType: LedgerType.payable);

      final matches = await merchants.findMatches('Existing Name', ledgerType: LedgerType.payable);
      expect(matches, hasLength(2));
      expect(matches.map((item) => item.id).toSet(), {
        merchant.id,
        otherMerchant.id,
      });
      expect((await debts.forMerchant(merchant.id, ledgerType: LedgerType.payable)).single.id, debt.id);
      expect(
        (await debts.forMerchant(otherMerchant.id, ledgerType: LedgerType.payable)).single.id,
        otherDebt.id,
      );
    },
  );

  test('merchant searches and matches are isolated by ledger', () async {
    final payable = await merchants.create(
      'Shared Name',
      ledgerType: LedgerType.payable,
    );
    final receivable = await merchants.create(
      'Shared Name',
      ledgerType: LedgerType.receivable,
    );

    expect(
      await merchants.findMatches(
        'Shared Name',
        ledgerType: LedgerType.payable,
      ),
      [payable],
    );
    expect(
      await merchants.findMatches(
        'Shared Name',
        ledgerType: LedgerType.receivable,
      ),
      [receivable],
    );
  });

  test('cross-ledger merchant merge is rejected', () async {
    final payable = await merchants.create(
      'Payable Person',
      ledgerType: LedgerType.payable,
    );
    final receivable = await merchants.create(
      'Receivable Person',
      ledgerType: LedgerType.receivable,
    );

    await expectLater(
      merchants.previewMerge(
        targetMerchantId: payable.id,
        sourceMerchantId: receivable.id,
        ledgerType: LedgerType.payable,
      ),
      throwsA(isA<LedgerMismatchException>()),
    );
  });

  test(
    'most indebted merchants are positive, ordered, and limited to three',
    () async {
      final first = await merchants.create('First', ledgerType: LedgerType.payable);
      final second = await merchants.create('Second', ledgerType: LedgerType.payable);
      final third = await merchants.create('Third', ledgerType: LedgerType.payable);
      final fourth = await merchants.create('Fourth', ledgerType: LedgerType.payable);
      final credit = await merchants.create('Credit', ledgerType: LedgerType.payable);

      await debts.create(merchantId: first.id, amount: 400, ledgerType: LedgerType.payable);
      await debts.create(merchantId: second.id, amount: 300, ledgerType: LedgerType.payable);
      await debts.create(merchantId: third.id, amount: 200, ledgerType: LedgerType.payable);
      await debts.create(merchantId: fourth.id, amount: 100, ledgerType: LedgerType.payable);
      await debts.create(merchantId: credit.id, amount: 10, ledgerType: LedgerType.payable);
      await payments.create(merchantId: credit.id, amount: 20, ledgerType: LedgerType.payable);

      final balances = merchants.calculateBalances(
        merchants: await merchants.getAll(ledgerType: LedgerType.payable),
        debts: await debts.getAll(ledgerType: LedgerType.payable),
        payments: await payments.getAll(ledgerType: LedgerType.payable),
        ledgerType: LedgerType.payable,
      );
      final result = merchants.mostIndebted(
        balances,
        ledgerType: LedgerType.payable,
      );

      expect(result.map((item) => item.merchant.name), [
        'First',
        'Second',
        'Third',
      ]);
    },
  );

  test('merge preserves balance, records, and transaction fields', () async {
    final target = await merchants.create('Target Store', ledgerType: LedgerType.payable);
    final source = await merchants.create('Source Store', ledgerType: LedgerType.payable);
    final targetDebt = await debts.create(merchantId: target.id, amount: 100, ledgerType: LedgerType.payable);
    final sourceDebt = await debts.create(
      merchantId: source.id,
      amount: 50,
      description: 'Unchanged debt note',
      transactionDate: DateTime(2024, 3, 10),
      items: const [
        DebtItemInput(name: 'Tea', quantityMilli: 1000, unitPrice: 50),
      ], ledgerType: LedgerType.payable);
    final sourcePayment = await payments.create(
      merchantId: source.id,
      amount: 20,
      description: 'Unchanged payment note',
      receiptPath: 'receipt.jpg',
      transactionDate: DateTime(2024, 3, 11), ledgerType: LedgerType.payable);

    final preview = await merchants.previewMerge(
      targetMerchantId: target.id,
      sourceMerchantId: source.id, ledgerType: LedgerType.payable);
    expect(preview.debtCount, 1);
    expect(preview.paymentCount, 1);
    expect(preview.resultingBalance, 130);

    await merchants.mergeInto(
      targetMerchantId: target.id,
      sourceMerchantId: source.id, ledgerType: LedgerType.payable);

    expect(await merchants.balanceFor(target.id, ledgerType: LedgerType.payable), 130);
    expect(await debts.forMerchant(target.id, ledgerType: LedgerType.payable), hasLength(2));
    expect(await payments.forMerchant(target.id, ledgerType: LedgerType.payable), hasLength(1));
    expect(await merchants.getAll(ledgerType: LedgerType.payable), hasLength(1));
    final mergedSourceDebt = await (database.select(
      database.debts,
    )..where((table) => table.id.equals(sourceDebt.id))).getSingle();
    final unchangedTargetDebt = await (database.select(
      database.debts,
    )..where((table) => table.id.equals(targetDebt.id))).getSingle();
    final mergedSourcePayment = await (database.select(
      database.payments,
    )..where((table) => table.id.equals(sourcePayment.id))).getSingle();
    expect(mergedSourceDebt.merchantId, target.id);
    expect(mergedSourceDebt.amount, sourceDebt.amount);
    expect(mergedSourceDebt.description, sourceDebt.description);
    expect(mergedSourceDebt.transactionDate, sourceDebt.transactionDate);
    expect(mergedSourceDebt.createdAt, sourceDebt.createdAt);
    expect(mergedSourceDebt.updatedAt, sourceDebt.updatedAt);
    final mergedItems = await debts.getItemsForDebt(sourceDebt.id);
    expect(mergedItems.map((item) => item.name), ['Tea']);
    expect(mergedItems.single.lineTotal, mergedSourceDebt.amount);
    expect(unchangedTargetDebt, targetDebt);
    expect(mergedSourcePayment.merchantId, target.id);
    expect(mergedSourcePayment.amount, sourcePayment.amount);
    expect(mergedSourcePayment.description, sourcePayment.description);
    expect(mergedSourcePayment.receiptPath, sourcePayment.receiptPath);
    expect(mergedSourcePayment.transactionDate, sourcePayment.transactionDate);
    expect(mergedSourcePayment.createdAt, sourcePayment.createdAt);
    expect(mergedSourcePayment.updatedAt, sourcePayment.updatedAt);
  });

  test(
    'merge rolls back record reassignment if deleting source fails',
    () async {
      final target = await merchants.create('Target Store', ledgerType: LedgerType.payable);
      final source = await merchants.create('Source Store', ledgerType: LedgerType.payable);
      final debt = await debts.create(merchantId: source.id, amount: 50, ledgerType: LedgerType.payable);
      final payment = await payments.create(
        merchantId: source.id,
        amount: 20,
        receiptPath: 'receipt.jpg', ledgerType: LedgerType.payable);
      final archivedDebt = await debts.create(
        merchantId: source.id,
        amount: 10,
        transactionDate: DateTime(2020, 9, 1), ledgerType: LedgerType.payable);
      final archivedPayment = await payments.create(
        merchantId: source.id,
        amount: 10,
        transactionDate: DateTime(2020, 9, 2), ledgerType: LedgerType.payable);
      final archiveRepository = ArchiveRepository(database);
      final archivePreview = await archiveRepository.previewSettlement(
        merchantId: source.id,
        paymentId: archivedPayment.id, ledgerType: LedgerType.payable);
      final batch = await archiveRepository.archiveSettlement(archivePreview!, ledgerType: LedgerType.payable);
      await database.customStatement('''
      CREATE TRIGGER reject_source_merchant_delete
      BEFORE DELETE ON merchants
      WHEN OLD.id = ${source.id}
      BEGIN
        SELECT RAISE(ABORT, 'forced merge failure');
      END
    ''');

      await expectLater(
        merchants.mergeInto(
          targetMerchantId: target.id,
          sourceMerchantId: source.id, ledgerType: LedgerType.payable),
        throwsA(isA<Exception>()),
      );

      expect((await debts.forMerchant(source.id, ledgerType: LedgerType.payable)).single, debt);
      expect((await payments.forMerchant(source.id, ledgerType: LedgerType.payable)).single, payment);
      expect(await debts.forMerchant(target.id, ledgerType: LedgerType.payable), isEmpty);
      expect(await payments.forMerchant(target.id, ledgerType: LedgerType.payable), isEmpty);
      final unchangedArchivedDebt = await (database.select(
        database.debts,
      )..where((table) => table.id.equals(archivedDebt.id))).getSingle();
      final unchangedArchivedPayment = await (database.select(
        database.payments,
      )..where((table) => table.id.equals(archivedPayment.id))).getSingle();
      final unchangedBatch = await (database.select(
        database.archiveBatches,
      )..where((table) => table.id.equals(batch.id))).getSingle();
      expect(unchangedArchivedDebt.merchantId, source.id);
      expect(unchangedArchivedDebt.archiveBatchId, batch.id);
      expect(unchangedArchivedPayment.merchantId, source.id);
      expect(unchangedArchivedPayment.archiveBatchId, batch.id);
      expect(unchangedBatch.merchantId, source.id);
      expect(await merchants.getAll(ledgerType: LedgerType.payable), hasLength(2));
    },
  );

  test('merge moves archived records and their batch to the target', () async {
    final target = await merchants.create('Archive Target', ledgerType: LedgerType.payable);
    final source = await merchants.create('Archive Source', ledgerType: LedgerType.payable);
    final sourceDebt = await debts.create(
      merchantId: source.id,
      amount: 65,
      transactionDate: DateTime(2020, 10, 1), ledgerType: LedgerType.payable);
    final sourcePayment = await payments.create(
      merchantId: source.id,
      amount: 65,
      transactionDate: DateTime(2020, 10, 2), ledgerType: LedgerType.payable);
    final archive = ArchiveRepository(database);
    final preview = await archive.previewSettlement(
      merchantId: source.id,
      paymentId: sourcePayment.id, ledgerType: LedgerType.payable);
    final batch = await archive.archiveSettlement(preview!, ledgerType: LedgerType.payable);

    await merchants.mergeInto(
      targetMerchantId: target.id,
      sourceMerchantId: source.id, ledgerType: LedgerType.payable);

    final movedDebt = await (database.select(
      database.debts,
    )..where((table) => table.id.equals(sourceDebt.id))).getSingle();
    final movedPayment = await (database.select(
      database.payments,
    )..where((table) => table.id.equals(sourcePayment.id))).getSingle();
    final movedBatch = await (database.select(
      database.archiveBatches,
    )..where((table) => table.id.equals(batch.id))).getSingle();
    expect(movedDebt.merchantId, target.id);
    expect(movedDebt.archiveBatchId, batch.id);
    expect(movedPayment.merchantId, target.id);
    expect(movedPayment.archiveBatchId, batch.id);
    expect(movedBatch.merchantId, target.id);
    expect(await debts.forMerchant(target.id, ledgerType: LedgerType.payable), isEmpty);
    expect(await payments.forMerchant(target.id, ledgerType: LedgerType.payable), isEmpty);
    expect(await merchants.getAll(ledgerType: LedgerType.payable), hasLength(1));
  });

  test('merchant cannot be merged into itself', () async {
    final merchant = await merchants.create('Same Store', ledgerType: LedgerType.payable);
    await expectLater(
      merchants.mergeInto(
        targetMerchantId: merchant.id,
        sourceMerchantId: merchant.id, ledgerType: LedgerType.payable),
      throwsArgumentError,
    );
    expect(await merchants.getAll(ledgerType: LedgerType.payable), hasLength(1));
  });
}
