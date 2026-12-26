import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/ledger_mismatch_exception.dart';
import '../../../core/domain/ledger_type.dart';
import '../../../core/utils/ledger_calculator.dart';
import '../../../core/utils/merchant_normalizer.dart';
import '../../ledger/data/active_record_query.dart';

class ArchiveBatchSummary {
  const ArchiveBatchSummary({required this.batch, required this.merchant});

  final ArchiveBatch batch;
  final Merchant merchant;
}

class ArchiveMerchantGroup {
  const ArchiveMerchantGroup({required this.merchant, required this.batches});

  final Merchant merchant;
  final List<ArchiveBatchSummary> batches;
}

class ArchiveTransaction {
  const ArchiveTransaction({
    required this.position,
    this.description,
    this.receiptPath,
  });

  final LedgerPosition position;
  final String? description;
  final String? receiptPath;
}

class ArchiveBatchDetails {
  const ArchiveBatchDetails({
    required this.batch,
    required this.merchant,
    required this.debtCount,
    required this.paymentCount,
    required this.transactions,
  });

  final ArchiveBatch batch;
  final Merchant merchant;
  final int debtCount;
  final int paymentCount;
  final List<ArchiveTransaction> transactions;
}

class SettlementArchivePreview {
  const SettlementArchivePreview({
    required this.merchantId,
    required this.paymentId,
    required this.debtCount,
    required this.paymentCount,
    required this.totalAmount,
    required this.firstTransactionDate,
    required this.lastTransactionDate,
    required this.afterCount,
    required this.recordKeys,
  });

  final int merchantId;
  final int paymentId;
  final int debtCount;
  final int paymentCount;
  final int totalAmount;
  final String firstTransactionDate;
  final String lastTransactionDate;
  final int afterCount;
  final List<String> recordKeys;

  int get recordCount => debtCount + paymentCount;
}

class ArchiveRepository {
  ArchiveRepository(this.database);

  final AppDatabase database;

  Future<int> batchCount({required LedgerType ledgerType}) async {
    final count = database.archiveBatches.id.count();
    final row =
        await (database.selectOnly(database.archiveBatches).join([
                innerJoin(
                  database.merchants,
                  database.merchants.id.equalsExp(
                    database.archiveBatches.merchantId,
                  ),
                ),
              ])
              ..addColumns([count])
              ..where(
                database.merchants.ledgerType.equals(ledgerType.databaseName),
              ))
            .getSingle();
    return row.read(count) ?? 0;
  }

  Future<List<ArchiveMerchantGroup>> batchesGroupedByMerchant({
    String searchQuery = '',
    required LedgerType ledgerType,
  }) async {
    final normalizedQuery = MerchantNormalizer.normalize(searchQuery);
    final rows =
        await (database.select(database.archiveBatches).join([
                innerJoin(
                  database.merchants,
                  database.merchants.id.equalsExp(
                    database.archiveBatches.merchantId,
                  ),
                ),
              ])
              ..where(
                database.merchants.ledgerType.equals(ledgerType.databaseName),
              )
              ..orderBy([
                OrderingTerm(
                  expression: database.archiveBatches.archivedAt,
                  mode: OrderingMode.desc,
                ),
                OrderingTerm(
                  expression: database.archiveBatches.id,
                  mode: OrderingMode.desc,
                ),
                OrderingTerm(expression: database.merchants.name),
              ]))
            .get();

    final groups = <int, List<ArchiveBatchSummary>>{};
    final merchantsById = <int, Merchant>{};
    for (final row in rows) {
      final merchant = row.readTable(database.merchants);
      if (normalizedQuery.isNotEmpty &&
          !merchant.normalizedName.contains(normalizedQuery)) {
        continue;
      }
      final batch = row.readTable(database.archiveBatches);
      merchantsById[merchant.id] = merchant;
      groups
          .putIfAbsent(merchant.id, () => <ArchiveBatchSummary>[])
          .add(ArchiveBatchSummary(batch: batch, merchant: merchant));
    }

    return [
      for (final entry in groups.entries)
        ArchiveMerchantGroup(
          merchant: merchantsById[entry.key]!,
          batches: List.unmodifiable(entry.value),
        ),
    ];
  }

  Future<ArchiveBatchDetails> batchDetails(
    int batchId, {
    required LedgerType ledgerType,
  }) async {
    final batch = await (database.select(
      database.archiveBatches,
    )..where((table) => table.id.equals(batchId))).getSingleOrNull();
    if (batch == null) throw StateError('Archive batch not found');
    final merchant =
        await (database.select(database.merchants)..where(
              (table) =>
                  table.id.equals(batch.merchantId) &
                  table.ledgerType.equals(ledgerType.databaseName),
            ))
            .getSingle();

    final debts = await (database.select(
      database.debts,
    )..where((table) => table.archiveBatchId.equals(batchId))).get();
    final payments = await (database.select(
      database.payments,
    )..where((table) => table.archiveBatchId.equals(batchId))).get();
    final debtById = {for (final debt in debts) debt.id: debt};
    final paymentById = {for (final payment in payments) payment.id: payment};
    final entries = <LedgerEntry>[
      for (final debt in debts)
        LedgerEntry(
          id: debt.id,
          createdAt: debt.createdAt,
          transactionDate: debt.transactionDate,
          amount: debt.amount,
          isDebt: true,
        ),
      for (final payment in payments)
        LedgerEntry(
          id: payment.id,
          createdAt: payment.createdAt,
          transactionDate: payment.transactionDate,
          amount: payment.amount,
          isDebt: false,
        ),
    ];
    final transactions = [
      for (final position in LedgerCalculator.timeline(entries))
        ArchiveTransaction(
          position: position,
          description: position.entry.isDebt
              ? debtById[position.entry.id]?.description
              : paymentById[position.entry.id]?.description,
          receiptPath: position.entry.isDebt
              ? null
              : paymentById[position.entry.id]?.receiptPath,
        ),
    ];

    return ArchiveBatchDetails(
      batch: batch,
      merchant: merchant,
      debtCount: debts.length,
      paymentCount: payments.length,
      transactions: List.unmodifiable(transactions),
    );
  }

  Future<SettlementArchivePreview?> previewSettlement({
    required int merchantId,
    required int paymentId,
    required LedgerType ledgerType,
  }) async {
    await _requireMerchantLedger(merchantId, ledgerType);
    final debts = await ActiveRecordQuery.debts(
      database,
      ledgerType: ledgerType,
      merchantId: merchantId,
    );
    final payments = await ActiveRecordQuery.payments(
      database,
      ledgerType: ledgerType,
      merchantId: merchantId,
    );
    return _settlementPreview(
      merchantId: merchantId,
      paymentId: paymentId,
      debts: debts,
      payments: payments,
    );
  }

  Future<ArchiveBatch> archiveSettlement(
    SettlementArchivePreview confirmedPreview, {
    required LedgerType ledgerType,
  }) {
    return database.transaction(() async {
      await _requireMerchantLedger(confirmedPreview.merchantId, ledgerType);
      final debts = await ActiveRecordQuery.debts(
        database,
        ledgerType: ledgerType,
        merchantId: confirmedPreview.merchantId,
      );
      final payments = await ActiveRecordQuery.payments(
        database,
        ledgerType: ledgerType,
        merchantId: confirmedPreview.merchantId,
      );
      final currentPreview = _settlementPreview(
        merchantId: confirmedPreview.merchantId,
        paymentId: confirmedPreview.paymentId,
        debts: debts,
        payments: payments,
      );
      if (currentPreview == null ||
          !_samePreview(currentPreview, confirmedPreview)) {
        throw StateError('The settlement changed; nothing was archived');
      }
      if (currentPreview.totalAmount !=
          _paymentAmountFor(currentPreview, payments)) {
        throw StateError('The archived records do not balance to zero');
      }

      final archivedAt = DateTime.now().toUtc().toIso8601String();
      final batch = await database
          .into(database.archiveBatches)
          .insertReturning(
            ArchiveBatchesCompanion.insert(
              merchantId: confirmedPreview.merchantId,
              archivedAt: archivedAt,
              recordCount: currentPreview.recordCount,
              totalAmount: currentPreview.totalAmount,
              firstTransactionDate: currentPreview.firstTransactionDate,
              lastTransactionDate: currentPreview.lastTransactionDate,
            ),
          );
      final debtIds = [
        for (final key in currentPreview.recordKeys)
          if (key.startsWith('d:')) int.parse(key.substring(2)),
      ];
      final paymentIds = [
        for (final key in currentPreview.recordKeys)
          if (key.startsWith('p:')) int.parse(key.substring(2)),
      ];
      final updatedDebts = debtIds.isEmpty
          ? 0
          : await (database.update(database.debts)..where(
                  (table) =>
                      table.merchantId.equals(confirmedPreview.merchantId) &
                      table.id.isIn(debtIds) &
                      ActiveRecordQuery.debtIsActive(table),
                ))
                .write(
                  DebtsCompanion(
                    archiveBatchId: Value(batch.id),
                    archivedAt: Value(archivedAt),
                  ),
                );
      final updatedPayments = paymentIds.isEmpty
          ? 0
          : await (database.update(database.payments)..where(
                  (table) =>
                      table.merchantId.equals(confirmedPreview.merchantId) &
                      table.id.isIn(paymentIds) &
                      ActiveRecordQuery.paymentIsActive(table),
                ))
                .write(
                  PaymentsCompanion(
                    archiveBatchId: Value(batch.id),
                    archivedAt: Value(archivedAt),
                  ),
                );
      if (updatedDebts != debtIds.length ||
          updatedPayments != paymentIds.length) {
        throw StateError('The settlement records changed during archiving');
      }
      return batch;
    });
  }

  Future<ArchiveBatch> restoreBatch(
    int batchId, {
    required LedgerType ledgerType,
  }) {
    return database.transaction(() async {
      final batch = await (database.select(
        database.archiveBatches,
      )..where((table) => table.id.equals(batchId))).getSingleOrNull();
      if (batch == null) throw StateError('Archive batch not found');
      await _requireBatchLedger(batch.merchantId, ledgerType);

      final debts = await (database.select(
        database.debts,
      )..where((table) => table.archiveBatchId.equals(batchId))).get();
      final payments = await (database.select(
        database.payments,
      )..where((table) => table.archiveBatchId.equals(batchId))).get();
      if (debts.length + payments.length != batch.recordCount) {
        throw StateError('Archive batch record count is inconsistent');
      }

      await (database.update(
        database.debts,
      )..where((table) => table.archiveBatchId.equals(batchId))).write(
        const DebtsCompanion(
          archiveBatchId: Value(null),
          archivedAt: Value(null),
        ),
      );
      await (database.update(
        database.payments,
      )..where((table) => table.archiveBatchId.equals(batchId))).write(
        const PaymentsCompanion(
          archiveBatchId: Value(null),
          archivedAt: Value(null),
        ),
      );
      final deleted = await (database.delete(
        database.archiveBatches,
      )..where((table) => table.id.equals(batchId))).go();
      if (deleted != 1) throw StateError('Archive batch could not be restored');
      return batch;
    });
  }

  Future<List<String>> deleteBatchPermanently(
    int batchId, {
    required LedgerType ledgerType,
  }) {
    return database.transaction(() async {
      final batch = await (database.select(
        database.archiveBatches,
      )..where((table) => table.id.equals(batchId))).getSingleOrNull();
      if (batch == null) throw StateError('Archive batch not found');
      await _requireBatchLedger(batch.merchantId, ledgerType);

      final debts = await (database.select(
        database.debts,
      )..where((table) => table.archiveBatchId.equals(batchId))).get();
      final payments = await (database.select(
        database.payments,
      )..where((table) => table.archiveBatchId.equals(batchId))).get();
      if (debts.length + payments.length != batch.recordCount) {
        throw StateError('Archive batch record count is inconsistent');
      }

      final deletedDebts = await (database.delete(
        database.debts,
      )..where((table) => table.archiveBatchId.equals(batchId))).go();
      final deletedPayments = await (database.delete(
        database.payments,
      )..where((table) => table.archiveBatchId.equals(batchId))).go();
      final deletedBatch = await (database.delete(
        database.archiveBatches,
      )..where((table) => table.id.equals(batchId))).go();
      if (deletedDebts + deletedPayments != batch.recordCount ||
          deletedBatch != 1) {
        throw StateError('Archive batch could not be deleted');
      }
      return [
        for (final payment in payments)
          if (payment.receiptPath != null) payment.receiptPath!,
      ];
    });
  }

  SettlementArchivePreview? _settlementPreview({
    required int merchantId,
    required int paymentId,
    required List<Debt> debts,
    required List<Payment> payments,
  }) {
    final entries = <LedgerEntry>[
      for (final debt in debts)
        LedgerEntry(
          id: debt.id,
          createdAt: debt.createdAt,
          transactionDate: debt.transactionDate,
          amount: debt.amount,
          isDebt: true,
        ),
      for (final payment in payments)
        LedgerEntry(
          id: payment.id,
          createdAt: payment.createdAt,
          transactionDate: payment.transactionDate,
          amount: payment.amount,
          isDebt: false,
        ),
    ];
    final timeline = LedgerCalculator.chronologicalTimeline(entries);
    final settlingIndex = timeline.indexWhere(
      (position) =>
          !position.entry.isDebt &&
          position.entry.id == paymentId &&
          position.runningBalance == 0,
    );
    if (settlingIndex < 0) return null;

    final prefix = timeline.take(settlingIndex + 1).toList(growable: false);
    final debtCount = prefix.where((item) => item.entry.isDebt).length;
    final paymentCount = prefix.length - debtCount;
    final totalAmount = prefix.fold<int>(
      0,
      (sum, item) => item.entry.isDebt ? sum + item.entry.amount : sum,
    );
    final paymentAmount = prefix.fold<int>(
      0,
      (sum, item) => item.entry.isDebt ? sum : sum + item.entry.amount,
    );
    if (totalAmount != paymentAmount) {
      throw StateError('The settlement records do not balance to zero');
    }

    return SettlementArchivePreview(
      merchantId: merchantId,
      paymentId: paymentId,
      debtCount: debtCount,
      paymentCount: paymentCount,
      totalAmount: totalAmount,
      firstTransactionDate: prefix.first.entry.transactionDate,
      lastTransactionDate: prefix.last.entry.transactionDate,
      afterCount: timeline.length - settlingIndex - 1,
      recordKeys: [
        for (final position in prefix)
          '${position.entry.isDebt ? 'd' : 'p'}:${position.entry.id}',
      ],
    );
  }

  Future<void> _requireBatchLedger(
    int merchantId,
    LedgerType ledgerType,
  ) async {
    final merchant = await (database.select(
      database.merchants,
    )..where((table) => table.id.equals(merchantId))).getSingleOrNull();
    if (merchant != null && merchant.ledgerType != ledgerType.databaseName) {
      throw LedgerMismatchException(
        recordType: 'archive merchant',
        recordId: merchantId,
        expectedLedger: ledgerType,
      );
    }
    if (merchant == null) {
      throw StateError('Archive batch merchant not found');
    }
  }

  Future<void> _requireMerchantLedger(
    int merchantId,
    LedgerType ledgerType,
  ) async {
    final merchant = await (database.select(
      database.merchants,
    )..where((table) => table.id.equals(merchantId))).getSingleOrNull();
    if (merchant == null) throw StateError('Merchant not found');
    if (merchant.ledgerType != ledgerType.databaseName) {
      throw LedgerMismatchException(
        recordType: 'merchant',
        recordId: merchantId,
        expectedLedger: ledgerType,
      );
    }
  }

  bool _samePreview(
    SettlementArchivePreview current,
    SettlementArchivePreview confirmed,
  ) {
    if (current.merchantId != confirmed.merchantId ||
        current.paymentId != confirmed.paymentId ||
        current.debtCount != confirmed.debtCount ||
        current.paymentCount != confirmed.paymentCount ||
        current.totalAmount != confirmed.totalAmount ||
        current.firstTransactionDate != confirmed.firstTransactionDate ||
        current.lastTransactionDate != confirmed.lastTransactionDate ||
        current.afterCount != confirmed.afterCount ||
        current.recordKeys.length != confirmed.recordKeys.length) {
      return false;
    }
    for (var index = 0; index < current.recordKeys.length; index++) {
      if (current.recordKeys[index] != confirmed.recordKeys[index]) {
        return false;
      }
    }
    return true;
  }

  int _paymentAmountFor(
    SettlementArchivePreview preview,
    List<Payment> payments,
  ) {
    final ids = {
      for (final key in preview.recordKeys)
        if (key.startsWith('p:')) int.parse(key.substring(2)),
    };
    return payments
        .where((payment) => ids.contains(payment.id))
        .fold<int>(0, (sum, payment) => sum + payment.amount);
  }
}
