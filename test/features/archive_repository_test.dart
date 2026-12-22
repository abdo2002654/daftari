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
      final merchant = await merchants.create('Active Store');
      final oldDebt = await debts.create(merchantId: merchant.id, amount: 80);
      final oldPayment = await payments.create(
        merchantId: merchant.id,
        amount: 80,
        receiptPath: 'old.jpg',
      );
      final activeDebt = await debts.create(
        merchantId: merchant.id,
        amount: 30,
      );
      final activePayment = await payments.create(
        merchantId: merchant.id,
        amount: 10,
      );
      final archivedOnlyMerchant = await merchants.create('Archived Store');
      final archivedOnlyDebt = await debts.create(
        merchantId: archivedOnlyMerchant.id,
        amount: 25,
      );
      final archivedOnlyPayment = await payments.create(
        merchantId: archivedOnlyMerchant.id,
        amount: 25,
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

      expect((await debts.getAll()).map((item) => item.id), [activeDebt.id]);
      expect((await payments.getAll()).map((item) => item.id), [
        activePayment.id,
      ]);
      expect(await debts.total(), 30);
      expect(await payments.total(), 10);
      expect(await merchants.balanceFor(merchant.id), 20);
      expect(
        merchants
            .calculateBalances(
              merchants: await merchants.getAll(),
              debts: await database.select(database.debts).get(),
              payments: await database.select(database.payments).get(),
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
        await payments.isReceiptUsed('old.jpg'),
        isTrue,
        reason: 'Archived receipts remain referenced until permanent deletion',
      );
      await expectLater(
        debts.update(id: oldDebt.id, amount: 90),
        throwsStateError,
      );
      await expectLater(debts.delete(oldDebt.id), throwsStateError);
      await expectLater(
        payments.update(id: oldPayment.id, amount: 90),
        throwsStateError,
      );
      await expectLater(payments.delete(oldPayment.id), throwsStateError);
      expect(await archive.batchCount(), 2);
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
      final merchant = await merchants.create('Prefix Store');
      await debts.create(
        merchantId: merchant.id,
        amount: 100,
        transactionDate: DateTime(2020, 1, 1),
      );

      final settlingPayment = await payments.create(
        merchantId: merchant.id,
        amount: 100,
        transactionDate: DateTime(2020, 1, 2),
      );
      final laterDebt = await debts.create(
        merchantId: merchant.id,
        amount: 40,
        transactionDate: DateTime(2020, 1, 3),
      );
      final laterPayment = await payments.create(
        merchantId: merchant.id,
        amount: 5,
        transactionDate: DateTime(2020, 1, 4),
      );
      final balanceBefore = await merchants.balanceFor(merchant.id);
      final dashboard = DashboardCubit(
        debtRepository: debts,
        paymentRepository: payments,
        merchantRepository: merchants,
        backupService: BackupService(database: database),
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
      );

      expect(preview, isNotNull);
      expect(preview!.debtCount, 1);
      expect(preview.paymentCount, 1);
      expect(preview.totalAmount, 100);
      expect(preview.afterCount, 2);
      final batch = await archive.archiveSettlement(preview);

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
      expect((await debts.forMerchant(merchant.id)).single.id, laterDebt.id);
      expect(
        (await payments.forMerchant(merchant.id)).single.id,
        laterPayment.id,
      );
      expect(await merchants.balanceFor(merchant.id), balanceBefore);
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
      final merchant = await merchants.create('Items Archive Store');
      final debt = await debts.create(
        merchantId: merchant.id,
        amount: 50,
        items: const [
          DebtItemInput(name: 'Tea', quantityMilli: 1000, unitPrice: 50),
        ],
      );
      final payment = await payments.create(
        merchantId: merchant.id,
        amount: 50,
      );

      final preview = await archive.previewSettlement(
        merchantId: merchant.id,
        paymentId: payment.id,
      );
      final batch = await archive.archiveSettlement(preview!);
      expect((await debts.getItemsForDebt(debt.id)).single.name, 'Tea');

      await archive.restoreBatch(batch.id);
      expect((await debts.getItemsForDebt(debt.id)).single.lineTotal, 50);

      final secondPreview = await archive.previewSettlement(
        merchantId: merchant.id,
        paymentId: payment.id,
      );
      final secondBatch = await archive.archiveSettlement(secondPreview!);
      await archive.deleteBatchPermanently(secondBatch.id);
      expect(await debts.getItemsForDebt(debt.id), isEmpty);
    },
  );

  test(
    'same-date and same-time ties archive deterministically by id',
    () async {
      final merchant = await merchants.create('Tie Store');
      final earlierDebt = await debts.create(
        merchantId: merchant.id,
        amount: 30,
        transactionDate: DateTime(2020, 2, 1),
      );
      final laterDebt = await debts.create(
        merchantId: merchant.id,
        amount: 7,
        transactionDate: DateTime(2020, 2, 1),
      );
      final settlingPayment = await payments.create(
        merchantId: merchant.id,
        amount: 30,
        transactionDate: DateTime(2020, 2, 1),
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
      );
      expect(preview, isNotNull);
      expect(preview!.recordKeys, [
        'd:${earlierDebt.id}',
        'p:${settlingPayment.id}',
      ]);
      await archive.archiveSettlement(preview);

      final remaining = await debts.forMerchant(merchant.id);
      expect(remaining.map((item) => item.id), [laterDebt.id]);
    },
  );

  test(
    'stale or inconsistent settlement preview aborts without changes',
    () async {
      final merchant = await merchants.create('Stale Store');
      await debts.create(
        merchantId: merchant.id,
        amount: 100,
        transactionDate: DateTime(2020, 3, 1),
      );
      final payment = await payments.create(
        merchantId: merchant.id,
        amount: 100,
        transactionDate: DateTime(2020, 3, 2),
      );
      final preview = await archive.previewSettlement(
        merchantId: merchant.id,
        paymentId: payment.id,
      );
      expect(preview, isNotNull);
      await database.customStatement(
        'UPDATE payments SET amount = 90 WHERE id = ${payment.id}',
      );

      await expectLater(archive.archiveSettlement(preview!), throwsStateError);
      expect(await archive.batchCount(), 0);
      expect(
        (await database.select(database.debts).get()).single.archiveBatchId,
        isNull,
      );
      expect(
        (await database.select(database.payments).get()).single.archiveBatchId,
        isNull,
      );
      expect(await merchants.balanceFor(merchant.id), 10);
    },
  );

  test(
    'restore removes the batch without changing its zero-sum balance',
    () async {
      final merchant = await merchants.create('Restore Store');
      await debts.create(
        merchantId: merchant.id,
        amount: 100,
        transactionDate: DateTime(2020, 4, 1),
      );
      final payment = await payments.create(
        merchantId: merchant.id,
        amount: 100,
        transactionDate: DateTime(2020, 4, 2),
      );
      final laterDebt = await debts.create(
        merchantId: merchant.id,
        amount: 15,
        transactionDate: DateTime(2020, 4, 3),
      );
      final preview = await archive.previewSettlement(
        merchantId: merchant.id,
        paymentId: payment.id,
      );
      final batch = await archive.archiveSettlement(preview!);
      final balanceAfterArchive = await merchants.balanceFor(merchant.id);

      await archive.restoreBatch(batch.id);

      expect(await archive.batchCount(), 0);
      expect(await merchants.balanceFor(merchant.id), balanceAfterArchive);
      expect(await merchants.balanceFor(merchant.id), 15);
      expect((await debts.forMerchant(merchant.id)).length, 2);
      expect((await payments.forMerchant(merchant.id)).length, 1);
      expect(
        (await debts.forMerchant(
          merchant.id,
        )).singleWhere((debt) => debt.id == laterDebt.id).archiveBatchId,
        isNull,
      );
    },
  );

  test('a later settlement point still works after an earlier batch', () async {
    final merchant = await merchants.create('Repeated Settlement Store');
    await debts.create(
      merchantId: merchant.id,
      amount: 50,
      transactionDate: DateTime(2020, 5, 1),
    );
    final firstPayment = await payments.create(
      merchantId: merchant.id,
      amount: 50,
      transactionDate: DateTime(2020, 5, 2),
    );
    await debts.create(
      merchantId: merchant.id,
      amount: 30,
      transactionDate: DateTime(2020, 5, 3),
    );
    final secondPayment = await payments.create(
      merchantId: merchant.id,
      amount: 30,
      transactionDate: DateTime(2020, 5, 4),
    );

    final firstPreview = await archive.previewSettlement(
      merchantId: merchant.id,
      paymentId: firstPayment.id,
    );
    await archive.archiveSettlement(firstPreview!);
    final secondPreview = await archive.previewSettlement(
      merchantId: merchant.id,
      paymentId: secondPayment.id,
    );
    expect(secondPreview, isNotNull);
    await archive.archiveSettlement(secondPreview!);

    expect(await archive.batchCount(), 2);
    expect(await debts.forMerchant(merchant.id), isEmpty);
    expect(await payments.forMerchant(merchant.id), isEmpty);
    expect(await merchants.balanceFor(merchant.id), 0);
  });

  test(
    'archive search normalizes Arabic names and groups newest batches first',
    () async {
      final merchant = await merchants.create('مُتجر النور');
      final otherMerchant = await merchants.create('Other Archive Store');
      for (final amount in [10, 20]) {
        final month = amount == 10 ? 1 : 2;
        final debt = await debts.create(
          merchantId: merchant.id,
          amount: amount,
          transactionDate: DateTime(2020, month, 1),
        );
        final payment = await payments.create(
          merchantId: merchant.id,
          amount: amount,
          transactionDate: DateTime(2020, month, 2),
        );
        final preview = await archive.previewSettlement(
          merchantId: merchant.id,
          paymentId: payment.id,
        );
        expect(preview!.debtCount, 1);
        expect(preview.recordKeys, contains('d:${debt.id}'));
        await archive.archiveSettlement(preview);
      }
      await debts.create(
        merchantId: otherMerchant.id,
        amount: 5,
        transactionDate: DateTime(2020, 3, 1),
      );
      final otherPayment = await payments.create(
        merchantId: otherMerchant.id,
        amount: 5,
        transactionDate: DateTime(2020, 3, 2),
      );
      final otherPreview = await archive.previewSettlement(
        merchantId: otherMerchant.id,
        paymentId: otherPayment.id,
      );
      await archive.archiveSettlement(otherPreview!);

      final groups = await archive.batchesGroupedByMerchant(
        searchQuery: 'متجر النور',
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
      final merchant = await merchants.create('Receipt Cleanup Store');
      await debts.create(
        merchantId: merchant.id,
        amount: 200,
        transactionDate: DateTime(2020, 8, 1),
      );
      await payments.create(
        merchantId: merchant.id,
        amount: 100,
        receiptPath: 'still-used.jpg',
        transactionDate: DateTime(2020, 8, 2),
      );
      final settlingPayment = await payments.create(
        merchantId: merchant.id,
        amount: 100,
        receiptPath: 'remove.jpg',
        transactionDate: DateTime(2020, 8, 3),
      );
      await payments.create(
        merchantId: merchant.id,
        amount: 5,
        receiptPath: 'still-used.jpg',
        transactionDate: DateTime(2020, 8, 4),
      );
      final preview = await archive.previewSettlement(
        merchantId: merchant.id,
        paymentId: settlingPayment.id,
      );
      final batch = await archive.archiveSettlement(preview!);
      final receiptService = _TrackingReceiptService();
      final service = ArchiveService(
        repository: archive,
        backupService: _SuccessfulBackupService(),
        paymentRepository: payments,
        receiptService: receiptService,
      );

      await service.permanentlyDeleteBatch(batch.id);

      expect(await archive.batchCount(), 0);
      expect((await database.select(database.debts).get()), isEmpty);
      expect(
        (await database.select(database.payments).get()).single.receiptPath,
        'still-used.jpg',
      );
      expect(receiptService.cleanedPaths, ['remove.jpg']);
    },
  );

  test('archived merchants cannot be deleted', () async {
    final merchant = await merchants.create('Do Not Delete');
    await debts.create(
      merchantId: merchant.id,
      amount: 20,
      transactionDate: DateTime(2020, 6, 1),
    );
    final payment = await payments.create(
      merchantId: merchant.id,
      amount: 20,
      transactionDate: DateTime(2020, 6, 2),
    );
    final preview = await archive.previewSettlement(
      merchantId: merchant.id,
      paymentId: payment.id,
    );
    await archive.archiveSettlement(preview!);

    await expectLater(merchants.deleteIfUnused(merchant.id), throwsStateError);
    expect((await merchants.getAll()).single.id, merchant.id);
  });

  test('failed safety backup prevents permanent deletion', () async {
    final merchant = await merchants.create('Backup Guard');
    await debts.create(
      merchantId: merchant.id,
      amount: 20,
      transactionDate: DateTime(2020, 7, 1),
    );
    final payment = await payments.create(
      merchantId: merchant.id,
      amount: 20,
      transactionDate: DateTime(2020, 7, 2),
    );
    final preview = await archive.previewSettlement(
      merchantId: merchant.id,
      paymentId: payment.id,
    );
    final batch = await archive.archiveSettlement(preview!);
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
    expect(await archive.batchCount(), 1);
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
