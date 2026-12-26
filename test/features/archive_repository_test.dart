import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/features/archive/data/archive_repository.dart';
import 'package:daftari/features/archive/data/archive_service.dart';
import 'package:daftari/features/backup/data/backup_service.dart';
import 'package:daftari/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/debts/domain/debt_item.dart';
import 'package:daftari/features/ledger/data/active_record_query.dart';
import 'package:daftari/features/merchants/data/merchant_repository.dart';
import 'package:daftari/features/payments/data/payment_repository.dart';
import 'package:daftari/core/storage/receipt_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daftari/core/domain/ledger_type.dart';

void main() {
  late AppDatabase database;
  late MerchantRepository merchants;
  late DebtRepository debts;
  late PaymentRepository payments;
  late ArchiveRepository archive;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    database = AppDatabase(NativeDatabase.memory());
    merchants = MerchantRepository(database);
    debts = DebtRepository(database);
    payments = PaymentRepository(database);
    archive = ArchiveRepository(database);
  });

  tearDown(() => database.close());

  test(
    'archived records are excluded and cannot be edited or deleted',
    () async {
      final merchant = await merchants.create(
        'Active Store',
        ledgerType: LedgerType.payable,
      );
      final oldDebt = await debts.create(
        merchantId: merchant.id,
        amount: 80,
        ledgerType: LedgerType.payable,
      );
      final oldPayment = await payments.create(
        merchantId: merchant.id,
        amount: 80,
        receiptPath: 'old.jpg',
        ledgerType: LedgerType.payable,
      );
      final activeDebt = await debts.create(
        merchantId: merchant.id,
        amount: 30,
        ledgerType: LedgerType.payable,
      );
      final activePayment = await payments.create(
        merchantId: merchant.id,
        amount: 10,
        ledgerType: LedgerType.payable,
      );
      final archivedOnlyMerchant = await merchants.create(
        'Archived Store',
        ledgerType: LedgerType.payable,
      );
      final archivedOnlyDebt = await debts.create(
        merchantId: archivedOnlyMerchant.id,
        amount: 25,
        ledgerType: LedgerType.payable,
      );
      final archivedOnlyPayment = await payments.create(
        merchantId: archivedOnlyMerchant.id,
        amount: 25,
        ledgerType: LedgerType.payable,
      );
      final now = DateTime.now().toUtc().toIso8601String();
      final batch = await _createBatch(
        database,
        merchantId: merchant.id,
        recordCount: 2,
        totalAmount: 80,
        archivedAt: now,
      );
      final archivedOnlyBatch = await _createBatch(
        database,
        merchantId: archivedOnlyMerchant.id,
        recordCount: 2,
        totalAmount: 25,
        archivedAt: now,
      );
      await (database.update(
        database.debts,
      )..where((table) => table.id.equals(oldDebt.id))).write(
        DebtsCompanion(archiveBatchId: Value(batch.id), archivedAt: Value(now)),
      );
      await (database.update(
        database.payments,
      )..where((table) => table.id.equals(oldPayment.id))).write(
        PaymentsCompanion(
          archiveBatchId: Value(batch.id),
          archivedAt: Value(now),
        ),
      );
      await (database.update(database.debts)
            ..where((table) => table.id.equals(archivedOnlyDebt.id)))
          .write(DebtsCompanion(archiveBatchId: Value(archivedOnlyBatch.id)));
      await (database.update(
        database.payments,
      )..where((table) => table.id.equals(archivedOnlyPayment.id))).write(
        PaymentsCompanion(archiveBatchId: Value(archivedOnlyBatch.id)),
      );

      expect(
        (await debts.getAll(
          ledgerType: LedgerType.payable,
        )).map((item) => item.id),
        [activeDebt.id],
      );
      expect(
        (await payments.getAll(
          ledgerType: LedgerType.payable,
        )).map((item) => item.id),
        [activePayment.id],
      );
      expect(await debts.total(ledgerType: LedgerType.payable), 30);
      expect(await payments.total(ledgerType: LedgerType.payable), 10);
      expect(
        await merchants.balanceFor(merchant.id, ledgerType: LedgerType.payable),
        20,
      );
      expect(
        merchants
            .calculateBalances(
              merchants: await merchants.getAll(ledgerType: LedgerType.payable),
              debts: await database.select(database.debts).get(),
              payments: await database.select(database.payments).get(),
              ledgerType: LedgerType.payable,
            )
            .singleWhere((item) => item.merchant.id == merchant.id)
            .balance,
        20,
      );
      expect(
        ActiveRecordQuery.merchantCount(
          debts: await database.select(database.debts).get(),
          payments: await database.select(database.payments).get(),
        ),
        1,
      );
      expect(
        await payments.isReceiptUsed('old.jpg', ledgerType: LedgerType.payable),
        isTrue,
        reason: 'Archived receipts remain referenced until permanent deletion',
      );
      await expectLater(
        debts.update(
          id: oldDebt.id,
          amount: 90,
          ledgerType: LedgerType.payable,
        ),
        throwsStateError,
      );
      await expectLater(
        debts.delete(oldDebt.id, ledgerType: LedgerType.payable),
        throwsStateError,
      );
      await expectLater(
        payments.update(
          id: oldPayment.id,
          amount: 90,
          ledgerType: LedgerType.payable,
        ),
        throwsStateError,
      );
      await expectLater(
        payments.delete(oldPayment.id, ledgerType: LedgerType.payable),
        throwsStateError,
      );
      expect(await archive.batchCount(ledgerType: LedgerType.payable), 2);
      expect(
        (await database.select(database.debts).get())
            .singleWhere((item) => item.id == oldDebt.id)
            .archiveBatchId,
        batch.id,
      );
    },
  );

  test(
    'archives through a settlement and leaves later records active',
    () async {
      final merchant = await merchants.create(
        'Prefix Store',
        ledgerType: LedgerType.payable,
      );
      await debts.create(
        merchantId: merchant.id,
        amount: 100,
        transactionDate: DateTime(2020, 1, 1),
        ledgerType: LedgerType.payable,
      );

      final settlingPayment = await payments.create(
        merchantId: merchant.id,
        amount: 100,
        transactionDate: DateTime(2020, 1, 2),
        ledgerType: LedgerType.payable,
      );
      final laterDebt = await debts.create(
        merchantId: merchant.id,
        amount: 40,
        transactionDate: DateTime(2020, 1, 3),
        ledgerType: LedgerType.payable,
      );
      final laterPayment = await payments.create(
        merchantId: merchant.id,
        amount: 5,
        transactionDate: DateTime(2020, 1, 4),
        ledgerType: LedgerType.payable,
      );
      final balanceBefore = await merchants.balanceFor(
        merchant.id,
        ledgerType: LedgerType.payable,
      );
      final dashboard = DashboardCubit(
        debtRepository: debts,
        paymentRepository: payments,
        merchantRepository: merchants,
        backupService: BackupService(database: database),
        ledgerType: LedgerType.payable,
      );
      await dashboard.load();
      final dashboardTotalsBefore = (
        dashboard.state.totalDebts,
        dashboard.state.totalPayments,
        dashboard.state.merchantCount,
      );
      final preview = await archive.previewSettlement(
        merchantId: merchant.id,
        paymentId: settlingPayment.id,
        ledgerType: LedgerType.payable,
      );

      expect(preview, isNotNull);
      expect(preview!.debtCount, 1);
      expect(preview.paymentCount, 1);
      expect(preview.totalAmount, 100);
      expect(preview.afterCount, 2);
      final batch = await archive.archiveSettlement(
        preview,
        ledgerType: LedgerType.payable,
      );

      final storedDebts = await database.select(database.debts).get();
      final storedPayments = await database.select(database.payments).get();
      expect(
        storedDebts
            .singleWhere((item) => item.transactionDate == '2020-01-01')
            .archiveBatchId,
        batch.id,
      );
      expect(
        storedPayments
            .singleWhere((item) => item.id == settlingPayment.id)
            .archiveBatchId,
        batch.id,
      );
      expect(
        storedDebts
            .singleWhere((item) => item.id == laterDebt.id)
            .archiveBatchId,
        isNull,
      );
      expect(
        storedPayments
            .singleWhere((item) => item.id == laterPayment.id)
            .archiveBatchId,
        isNull,
      );
      expect(
        (await debts.forMerchant(
          merchant.id,
          ledgerType: LedgerType.payable,
        )).single.id,
        laterDebt.id,
      );
      expect(
        (await payments.forMerchant(
          merchant.id,
          ledgerType: LedgerType.payable,
        )).single.id,
        laterPayment.id,
      );
      expect(
        await merchants.balanceFor(merchant.id, ledgerType: LedgerType.payable),
        balanceBefore,
      );
      await dashboard.load();
      expect((
        dashboard.state.totalDebts,
        dashboard.state.totalPayments,
        dashboard.state.merchantCount,
      ), dashboardTotalsBefore);
      expect(batch.totalAmount, 100);
      expect(batch.recordCount, 2);
      await dashboard.close();
    },
  );

  test(
    'debt items remain through archive restore and cascade on deletion',
    () async {
      final merchant = await merchants.create(
        'Items Archive Store',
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
      final payment = await payments.create(
        merchantId: merchant.id,
        amount: 50,
        ledgerType: LedgerType.payable,
      );

      final preview = await archive.previewSettlement(
        merchantId: merchant.id,
        paymentId: payment.id,
        ledgerType: LedgerType.payable,
      );
      final batch = await archive.archiveSettlement(
        preview!,
        ledgerType: LedgerType.payable,
      );
      expect((await debts.getItemsForDebt(debt.id)).single.name, 'Tea');

      await archive.restoreBatch(batch.id, ledgerType: LedgerType.payable);
      expect((await debts.getItemsForDebt(debt.id)).single.lineTotal, 50);

      final secondPreview = await archive.previewSettlement(
        merchantId: merchant.id,
        paymentId: payment.id,
        ledgerType: LedgerType.payable,
      );
      final secondBatch = await archive.archiveSettlement(
        secondPreview!,
        ledgerType: LedgerType.payable,
      );
      await archive.deleteBatchPermanently(
        secondBatch.id,
        ledgerType: LedgerType.payable,
      );
      expect(await debts.getItemsForDebt(debt.id), isEmpty);
    },
  );

  test(
    'same-date and same-time ties archive deterministically by id',
    () async {
      final merchant = await merchants.create(
        'Tie Store',
        ledgerType: LedgerType.payable,
      );
      final earlierDebt = await debts.create(
        merchantId: merchant.id,
        amount: 30,
        transactionDate: DateTime(2020, 2, 1),
        ledgerType: LedgerType.payable,
      );
      final laterDebt = await debts.create(
        merchantId: merchant.id,
        amount: 7,
        transactionDate: DateTime(2020, 2, 1),
        ledgerType: LedgerType.payable,
      );
      final settlingPayment = await payments.create(
        merchantId: merchant.id,
        amount: 30,
        transactionDate: DateTime(2020, 2, 1),
        ledgerType: LedgerType.payable,
      );
      await database.customStatement(
        "UPDATE debts SET created_at = '2020-02-01T10:00:00Z' "
        "WHERE merchant_id = ${merchant.id}",
      );
      await database.customStatement(
        "UPDATE payments SET created_at = '2020-02-01T10:00:00Z' "
        "WHERE merchant_id = ${merchant.id}",
      );

      final preview = await archive.previewSettlement(
        merchantId: merchant.id,
        paymentId: settlingPayment.id,
        ledgerType: LedgerType.payable,
      );
      expect(preview, isNotNull);
      expect(preview!.recordKeys, [
        'd:${earlierDebt.id}',
        'p:${settlingPayment.id}',
      ]);
      await archive.archiveSettlement(preview, ledgerType: LedgerType.payable);

      final remaining = await debts.forMerchant(
        merchant.id,
        ledgerType: LedgerType.payable,
      );
      expect(remaining.map((item) => item.id), [laterDebt.id]);
    },
  );

  test(
    'stale or inconsistent settlement preview aborts without changes',
    () async {
      final merchant = await merchants.create(
        'Stale Store',
        ledgerType: LedgerType.payable,
      );
      await debts.create(
        merchantId: merchant.id,
        amount: 100,
        transactionDate: DateTime(2020, 3, 1),
        ledgerType: LedgerType.payable,
      );
      final payment = await payments.create(
        merchantId: merchant.id,
        amount: 100,
        transactionDate: DateTime(2020, 3, 2),
        ledgerType: LedgerType.payable,
      );
      final preview = await archive.previewSettlement(
        merchantId: merchant.id,
        paymentId: payment.id,
        ledgerType: LedgerType.payable,
      );
      expect(preview, isNotNull);
      await database.customStatement(
        'UPDATE payments SET amount = 90 WHERE id = ${payment.id}',
      );

      await expectLater(
        archive.archiveSettlement(preview!, ledgerType: LedgerType.payable),
        throwsStateError,
      );
      expect(await archive.batchCount(ledgerType: LedgerType.payable), 0);
      expect(
        (await database.select(database.debts).get()).single.archiveBatchId,
        isNull,
      );
      expect(
        (await database.select(database.payments).get()).single.archiveBatchId,
        isNull,
      );
      expect(
        await merchants.balanceFor(merchant.id, ledgerType: LedgerType.payable),
        10,
      );
    },
  );

  test(
    'restore removes the batch without changing its zero-sum balance',
    () async {
      final merchant = await merchants.create(
        'Restore Store',
        ledgerType: LedgerType.payable,
      );
      await debts.create(
        merchantId: merchant.id,
        amount: 100,
        transactionDate: DateTime(2020, 4, 1),
        ledgerType: LedgerType.payable,
      );
      final payment = await payments.create(
        merchantId: merchant.id,
        amount: 100,
        transactionDate: DateTime(2020, 4, 2),
        ledgerType: LedgerType.payable,
      );
      final laterDebt = await debts.create(
        merchantId: merchant.id,
        amount: 15,
        transactionDate: DateTime(2020, 4, 3),
        ledgerType: LedgerType.payable,
      );
      final preview = await archive.previewSettlement(
        merchantId: merchant.id,
        paymentId: payment.id,
        ledgerType: LedgerType.payable,
      );
      final batch = await archive.archiveSettlement(
        preview!,
        ledgerType: LedgerType.payable,
      );
      final balanceAfterArchive = await merchants.balanceFor(
        merchant.id,
        ledgerType: LedgerType.payable,
      );

      await archive.restoreBatch(batch.id, ledgerType: LedgerType.payable);

      expect(await archive.batchCount(ledgerType: LedgerType.payable), 0);
      expect(
        await merchants.balanceFor(merchant.id, ledgerType: LedgerType.payable),
        balanceAfterArchive,
      );
      expect(
        await merchants.balanceFor(merchant.id, ledgerType: LedgerType.payable),
        15,
      );
      expect(
        (await debts.forMerchant(
          merchant.id,
          ledgerType: LedgerType.payable,
        )).length,
        2,
      );
      expect(
        (await payments.forMerchant(
          merchant.id,
          ledgerType: LedgerType.payable,
        )).length,
        1,
      );
      expect(
        (await debts.forMerchant(
          merchant.id,
          ledgerType: LedgerType.payable,
        )).singleWhere((debt) => debt.id == laterDebt.id).archiveBatchId,
        isNull,
      );
    },
  );

  test('a later settlement point still works after an earlier batch', () async {
    final merchant = await merchants.create(
      'Repeated Settlement Store',
      ledgerType: LedgerType.payable,
    );
    await debts.create(
      merchantId: merchant.id,
      amount: 50,
      transactionDate: DateTime(2020, 5, 1),
      ledgerType: LedgerType.payable,
    );
    final firstPayment = await payments.create(
      merchantId: merchant.id,
      amount: 50,
      transactionDate: DateTime(2020, 5, 2),
      ledgerType: LedgerType.payable,
    );
    await debts.create(
      merchantId: merchant.id,
      amount: 30,
      transactionDate: DateTime(2020, 5, 3),
      ledgerType: LedgerType.payable,
    );
    final secondPayment = await payments.create(
      merchantId: merchant.id,
      amount: 30,
      transactionDate: DateTime(2020, 5, 4),
      ledgerType: LedgerType.payable,
    );

    final firstPreview = await archive.previewSettlement(
      merchantId: merchant.id,
      paymentId: firstPayment.id,
      ledgerType: LedgerType.payable,
    );
    await archive.archiveSettlement(
      firstPreview!,
      ledgerType: LedgerType.payable,
    );
    final secondPreview = await archive.previewSettlement(
      merchantId: merchant.id,
      paymentId: secondPayment.id,
      ledgerType: LedgerType.payable,
    );
    expect(secondPreview, isNotNull);
    await archive.archiveSettlement(
      secondPreview!,
      ledgerType: LedgerType.payable,
    );

    expect(await archive.batchCount(ledgerType: LedgerType.payable), 2);
    expect(
      await debts.forMerchant(merchant.id, ledgerType: LedgerType.payable),
      isEmpty,
    );
    expect(
      await payments.forMerchant(merchant.id, ledgerType: LedgerType.payable),
      isEmpty,
    );
    expect(
      await merchants.balanceFor(merchant.id, ledgerType: LedgerType.payable),
      0,
    );
  });

  test(
    'archive search normalizes Arabic names and groups newest batches first',
    () async {
      final merchant = await merchants.create(
        'مُتجر النور',
        ledgerType: LedgerType.payable,
      );
      final otherMerchant = await merchants.create(
        'Other Archive Store',
        ledgerType: LedgerType.payable,
      );
      for (final amount in [10, 20]) {
        final month = amount == 10 ? 1 : 2;
        final debt = await debts.create(
          merchantId: merchant.id,
          amount: amount,
          transactionDate: DateTime(2020, month, 1),
          ledgerType: LedgerType.payable,
        );
        final payment = await payments.create(
          merchantId: merchant.id,
          amount: amount,
          transactionDate: DateTime(2020, month, 2),
          ledgerType: LedgerType.payable,
        );
        final preview = await archive.previewSettlement(
          merchantId: merchant.id,
          paymentId: payment.id,
          ledgerType: LedgerType.payable,
        );
        expect(preview!.debtCount, 1);
        expect(preview.recordKeys, contains('d:${debt.id}'));
        await archive.archiveSettlement(
          preview,
          ledgerType: LedgerType.payable,
        );
      }
      await debts.create(
        merchantId: otherMerchant.id,
        amount: 5,
        transactionDate: DateTime(2020, 3, 1),
        ledgerType: LedgerType.payable,
      );
      final otherPayment = await payments.create(
        merchantId: otherMerchant.id,
        amount: 5,
        transactionDate: DateTime(2020, 3, 2),
        ledgerType: LedgerType.payable,
      );
      final otherPreview = await archive.previewSettlement(
        merchantId: otherMerchant.id,
        paymentId: otherPayment.id,
        ledgerType: LedgerType.payable,
      );
      await archive.archiveSettlement(
        otherPreview!,
        ledgerType: LedgerType.payable,
      );

      final groups = await archive.batchesGroupedByMerchant(
        searchQuery: 'متجر النور',
        ledgerType: LedgerType.payable,
      );
      expect(groups, hasLength(1));
      expect(groups.single.merchant.name, 'مُتجر النور');
      expect(groups.single.batches.map((item) => item.batch.totalAmount), [
        20,
        10,
      ]);
    },
  );

  test(
    'permanent deletion cleans only receipts no longer referenced',
    () async {
      final merchant = await merchants.create(
        'Receipt Cleanup Store',
        ledgerType: LedgerType.payable,
      );
      await debts.create(
        merchantId: merchant.id,
        amount: 200,
        transactionDate: DateTime(2020, 8, 1),
        ledgerType: LedgerType.payable,
      );
      await payments.create(
        merchantId: merchant.id,
        amount: 100,
        receiptPath: 'still-used.jpg',
        transactionDate: DateTime(2020, 8, 2),
        ledgerType: LedgerType.payable,
      );
      final settlingPayment = await payments.create(
        merchantId: merchant.id,
        amount: 100,
        receiptPath: 'remove.jpg',
        transactionDate: DateTime(2020, 8, 3),
        ledgerType: LedgerType.payable,
      );
      await payments.create(
        merchantId: merchant.id,
        amount: 5,
        receiptPath: 'still-used.jpg',
        transactionDate: DateTime(2020, 8, 4),
        ledgerType: LedgerType.payable,
      );
      final preview = await archive.previewSettlement(
        merchantId: merchant.id,
        paymentId: settlingPayment.id,
        ledgerType: LedgerType.payable,
      );
      final batch = await archive.archiveSettlement(
        preview!,
        ledgerType: LedgerType.payable,
      );
      final receiptService = _TrackingReceiptService();
      final service = ArchiveService(
        repository: archive,
        backupService: _SuccessfulBackupService(),
        paymentRepository: payments,
        receiptService: receiptService,
      );

      await service.permanentlyDeleteBatch(batch.id);

      expect(await archive.batchCount(ledgerType: LedgerType.payable), 0);
      expect((await database.select(database.debts).get()), isEmpty);
      expect(
        (await database.select(database.payments).get()).single.receiptPath,
        'still-used.jpg',
      );
      expect(receiptService.cleanedPaths, ['remove.jpg']);
    },
  );

  test('archived merchants cannot be deleted', () async {
    final merchant = await merchants.create(
      'Do Not Delete',
      ledgerType: LedgerType.payable,
    );
    await debts.create(
      merchantId: merchant.id,
      amount: 20,
      transactionDate: DateTime(2020, 6, 1),
      ledgerType: LedgerType.payable,
    );
    final payment = await payments.create(
      merchantId: merchant.id,
      amount: 20,
      transactionDate: DateTime(2020, 6, 2),
      ledgerType: LedgerType.payable,
    );
    final preview = await archive.previewSettlement(
      merchantId: merchant.id,
      paymentId: payment.id,
      ledgerType: LedgerType.payable,
    );
    await archive.archiveSettlement(preview!, ledgerType: LedgerType.payable);

    await expectLater(
      merchants.deleteIfUnused(merchant.id, ledgerType: LedgerType.payable),
      throwsStateError,
    );
    expect(
      (await merchants.getAll(ledgerType: LedgerType.payable)).single.id,
      merchant.id,
    );
  });

  test('failed safety backup prevents permanent deletion', () async {
    final merchant = await merchants.create(
      'Backup Guard',
      ledgerType: LedgerType.payable,
    );
    await debts.create(
      merchantId: merchant.id,
      amount: 20,
      transactionDate: DateTime(2020, 7, 1),
      ledgerType: LedgerType.payable,
    );
    final payment = await payments.create(
      merchantId: merchant.id,
      amount: 20,
      transactionDate: DateTime(2020, 7, 2),
      ledgerType: LedgerType.payable,
    );
    final preview = await archive.previewSettlement(
      merchantId: merchant.id,
      paymentId: payment.id,
      ledgerType: LedgerType.payable,
    );
    final batch = await archive.archiveSettlement(
      preview!,
      ledgerType: LedgerType.payable,
    );
    final service = ArchiveService(
      repository: archive,
      backupService: _FailingBackupService(),
      paymentRepository: payments,
      receiptService: ReceiptService(),
    );

    await expectLater(
      service.permanentlyDeleteBatch(batch.id),
      throwsA(isA<ArchiveBackupException>()),
    );
    expect(await archive.batchCount(ledgerType: LedgerType.payable), 1);
    expect(
      (await database.select(database.debts).get()).single.archiveBatchId,
      batch.id,
    );
    expect(
      (await database.select(database.payments).get()).single.archiveBatchId,
      batch.id,
    );
  });
}

Future<ArchiveBatch> _createBatch(
  AppDatabase database, {
  required int merchantId,
  required int recordCount,
  required int totalAmount,
  required String archivedAt,
}) {
  return database
      .into(database.archiveBatches)
      .insertReturning(
        ArchiveBatchesCompanion.insert(
          merchantId: merchantId,
          archivedAt: archivedAt,
          recordCount: recordCount,
          totalAmount: totalAmount,
          firstTransactionDate: '2020-01-01',
          lastTransactionDate: '2020-01-02',
        ),
      );
}

class _FailingBackupService extends BackupService {
  @override
  Future<String> createLocalBackup() {
    throw StateError('backup unavailable');
  }
}

class _SuccessfulBackupService extends BackupService {
  @override
  Future<String> createLocalBackup() async => 'backup.zip';
}

class _TrackingReceiptService extends ReceiptService {
  final cleanedPaths = <String>[];

  @override
  Future<void> deleteIfUnused({
    required String? receiptPath,
    required Future<bool> Function(String path) isStillUsed,
  }) async {
    if (receiptPath == null) return;
    if (!await isStillUsed(receiptPath)) cleanedPaths.add(receiptPath);
  }
}
