import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/ledger_mismatch_exception.dart';
import '../../../core/domain/ledger_type.dart';
import '../../../core/utils/merchant_normalizer.dart';
import '../../ledger/data/active_record_query.dart';

class MerchantMergePreview {
  const MerchantMergePreview({
    required this.debtCount,
    required this.paymentCount,
    required this.resultingBalance,
  });

  final int debtCount;
  final int paymentCount;
  final int resultingBalance;
}

class MerchantBalance {
  const MerchantBalance({required this.merchant, required this.balance});

  final Merchant merchant;
  final int balance;
}

class MerchantRepository {
  MerchantRepository(this.database);

  final AppDatabase database;

  Future<List<Merchant>> findMatches(
    String rawName, {
    required LedgerType ledgerType,
  }) async {
    final normalizedName = MerchantNormalizer.normalize(rawName);
    if (normalizedName.isEmpty) return const [];
    return (database.select(database.merchants)
          ..where(
            (table) =>
                table.normalizedName.equals(normalizedName) &
                table.ledgerType.equals(ledgerType.databaseName),
          )
          ..orderBy([(table) => OrderingTerm(expression: table.createdAt)]))
        .get();
  }

  Future<Merchant> create(
    String rawName, {
    required LedgerType ledgerType,
    String? phone,
  }) async {
    final name = rawName.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) {
      throw ArgumentError('Merchant name cannot be empty');
    }

    final normalizedName = MerchantNormalizer.normalize(name);
    if (normalizedName.isEmpty) {
      throw ArgumentError('Merchant name cannot be empty');
    }

    final now = DateTime.now().toUtc().toIso8601String();
    return database
        .into(database.merchants)
        .insertReturning(
          MerchantsCompanion.insert(
            name: name,
            normalizedName: normalizedName,
            createdAt: now,
            ledgerType: Value(ledgerType.databaseName),
            phone: Value(phone),
          ),
        );
  }

  Future<List<Merchant>> search(
    String query, {
    required LedgerType ledgerType,
  }) {
    final normalized = MerchantNormalizer.normalize(query);
    if (normalized.isEmpty) {
      return (database.select(
            database.merchants,
          )..where((table) => table.ledgerType.equals(ledgerType.databaseName)))
          .get();
    }
    return (database.select(database.merchants)
          ..where(
            (table) =>
                table.normalizedName.like('%$normalized%') &
                table.ledgerType.equals(ledgerType.databaseName),
          )
          ..orderBy([(table) => OrderingTerm(expression: table.name)]))
        .get();
  }

  Future<List<Merchant>> getAll({required LedgerType ledgerType}) {
    return (database.select(database.merchants)
          ..where((table) => table.ledgerType.equals(ledgerType.databaseName))
          ..orderBy([(table) => OrderingTerm(expression: table.name)]))
        .get();
  }

  Future<Merchant?> getById(int merchantId) => (database.select(
    database.merchants,
  )..where((table) => table.id.equals(merchantId))).getSingleOrNull();

  Future<void> updatePhone(int merchantId, String? phone) async {
    final updated =
        await (database.update(database.merchants)
              ..where((table) => table.id.equals(merchantId)))
            .write(MerchantsCompanion(phone: Value(phone)));
    if (updated != 1) throw StateError('Merchant not found');
  }

  Future<int> balanceFor(
    int merchantId, {
    required LedgerType ledgerType,
  }) async {
    final debtRows = await ActiveRecordQuery.debts(
      database,
      ledgerType: ledgerType,
      merchantId: merchantId,
    );
    final paymentRows = await ActiveRecordQuery.payments(
      database,
      ledgerType: ledgerType,
      merchantId: merchantId,
    );
    final debts = debtRows.fold<int>(0, (sum, debt) => sum + debt.amount);
    final payments = paymentRows.fold<int>(
      0,
      (sum, payment) => sum + payment.amount,
    );
    return debts - payments;
  }

  List<MerchantBalance> calculateBalances({
    required List<Merchant> merchants,
    required List<Debt> debts,
    required List<Payment> payments,
    required LedgerType ledgerType,
  }) {
    final balances = <int, int>{
      for (final merchant in merchants) merchant.id: 0,
    };
    for (final debt in debts.where(ActiveRecordQuery.containsDebt)) {
      balances.update(
        debt.merchantId,
        (balance) => balance + debt.amount,
        ifAbsent: () => debt.amount,
      );
    }
    for (final payment in payments.where(ActiveRecordQuery.containsPayment)) {
      balances.update(
        payment.merchantId,
        (balance) => balance - payment.amount,
        ifAbsent: () => -payment.amount,
      );
    }
    return [
      for (final merchant in merchants)
        MerchantBalance(
          merchant: merchant,
          balance: balances[merchant.id] ?? 0,
        ),
    ];
  }

  List<MerchantBalance> mostIndebted(
    List<MerchantBalance> balances, {
    int limit = 3,
    required LedgerType ledgerType,
  }) {
    final due = balances.where((item) => item.balance > 0).toList()
      ..sort((left, right) {
        final balanceOrder = right.balance.compareTo(left.balance);
        return balanceOrder != 0
            ? balanceOrder
            : left.merchant.name.compareTo(right.merchant.name);
      });
    return due.take(limit).toList(growable: false);
  }

  Future<void> rename(
    int merchantId,
    String rawName, {
    required LedgerType ledgerType,
  }) async {
    final name = rawName.trim().replaceAll(RegExp(r'\s+'), ' ');
    final normalizedName = MerchantNormalizer.normalize(name);
    if (normalizedName.isEmpty) {
      throw ArgumentError('Merchant name cannot be empty');
    }

    final updated =
        await (database.update(database.merchants)..where(
              (table) =>
                  table.id.equals(merchantId) &
                  table.ledgerType.equals(ledgerType.databaseName),
            ))
            .write(
              MerchantsCompanion(
                name: Value(name),
                normalizedName: Value(normalizedName),
              ),
            );
    if (updated == 0) {
      throw StateError('Merchant not found');
    }
  }

  Future<MerchantMergePreview> previewMerge({
    required int targetMerchantId,
    required int sourceMerchantId,
    required LedgerType ledgerType,
  }) async {
    _validateMergeIds(targetMerchantId, sourceMerchantId);
    await _requireMerchants(
      targetMerchantId,
      sourceMerchantId,
      ledgerType: ledgerType,
    );

    final targetDebts = await _debtTotals(targetMerchantId);
    final sourceDebts = await _debtTotals(sourceMerchantId);
    final targetPayments = await _paymentTotals(targetMerchantId);
    final sourcePayments = await _paymentTotals(sourceMerchantId);

    return MerchantMergePreview(
      debtCount: sourceDebts.count,
      paymentCount: sourcePayments.count,
      resultingBalance:
          targetDebts.amount +
          sourceDebts.amount -
          targetPayments.amount -
          sourcePayments.amount,
    );
  }

  Future<void> mergeInto({
    required int targetMerchantId,
    required int sourceMerchantId,
    required LedgerType ledgerType,
  }) async {
    _validateMergeIds(targetMerchantId, sourceMerchantId);
    await database.transaction(() async {
      await _requireMerchants(
        targetMerchantId,
        sourceMerchantId,
        ledgerType: ledgerType,
      );
      await (database.update(database.debts)
            ..where((table) => table.merchantId.equals(sourceMerchantId)))
          .write(DebtsCompanion(merchantId: Value(targetMerchantId)));
      await (database.update(database.payments)
            ..where((table) => table.merchantId.equals(sourceMerchantId)))
          .write(PaymentsCompanion(merchantId: Value(targetMerchantId)));
      await (database.update(database.archiveBatches)
            ..where((table) => table.merchantId.equals(sourceMerchantId)))
          .write(ArchiveBatchesCompanion(merchantId: Value(targetMerchantId)));
      final deleted = await (database.delete(
        database.merchants,
      )..where((table) => table.id.equals(sourceMerchantId))).go();
      if (deleted != 1) {
        throw StateError('Source merchant was not deleted');
      }
    });
  }

  void _validateMergeIds(int targetMerchantId, int sourceMerchantId) {
    if (targetMerchantId == sourceMerchantId) {
      throw ArgumentError('A merchant cannot be merged into itself');
    }
  }

  Future<void> _requireMerchants(
    int targetId,
    int sourceId, {
    required LedgerType ledgerType,
  }) async {
    final merchants = await (database.select(
      database.merchants,
    )..where((table) => table.id.isIn([targetId, sourceId]))).get();
    final byId = {for (final merchant in merchants) merchant.id: merchant};
    if (!byId.containsKey(targetId) || !byId.containsKey(sourceId)) {
      throw StateError('Both merchants must exist');
    }
    for (final id in [targetId, sourceId]) {
      if (byId[id]?.ledgerType != ledgerType.databaseName) {
        throw LedgerMismatchException(
          recordType: 'merchant',
          recordId: id,
          expectedLedger: ledgerType,
        );
      }
    }
  }

  Future<_AmountTotals> _debtTotals(int merchantId) async {
    final total = database.debts.amount.sum();
    final row =
        await (database.selectOnly(database.debts)
              ..addColumns([database.debts.id.count(), total])
              ..where(
                database.debts.merchantId.equals(merchantId) &
                    ActiveRecordQuery.debtIsActive(database.debts),
              ))
            .getSingle();
    return _AmountTotals(
      count: row.read(database.debts.id.count()) ?? 0,
      amount: row.read(total) ?? 0,
    );
  }

  Future<_AmountTotals> _paymentTotals(int merchantId) async {
    final total = database.payments.amount.sum();
    final row =
        await (database.selectOnly(database.payments)
              ..addColumns([database.payments.id.count(), total])
              ..where(
                database.payments.merchantId.equals(merchantId) &
                    ActiveRecordQuery.paymentIsActive(database.payments),
              ))
            .getSingle();
    return _AmountTotals(
      count: row.read(database.payments.id.count()) ?? 0,
      amount: row.read(total) ?? 0,
    );
  }

  Future<void> deleteIfUnused(
    int merchantId, {
    required LedgerType ledgerType,
  }) async {
    await database.transaction(() async {
      final merchant =
          await (database.select(database.merchants)..where(
                (table) =>
                    table.id.equals(merchantId) &
                    table.ledgerType.equals(ledgerType.databaseName),
              ))
              .getSingleOrNull();
      if (merchant == null) {
        throw StateError('Merchant not found in ledger');
      }
      final debts =
          await (database.select(database.debts)
                ..where((table) => table.merchantId.equals(merchantId))
                ..limit(1))
              .get();
      if (debts.isNotEmpty) {
        throw StateError('Merchant has debts');
      }

      final payments =
          await (database.select(database.payments)
                ..where((table) => table.merchantId.equals(merchantId))
                ..limit(1))
              .get();
      if (payments.isNotEmpty) {
        throw StateError('Merchant has payments');
      }

      final batches =
          await (database.select(database.archiveBatches)
                ..where((table) => table.merchantId.equals(merchantId))
                ..limit(1))
              .get();
      if (batches.isNotEmpty) {
        throw StateError('Merchant has archived batches');
      }

      await (database.delete(
        database.merchants,
      )..where((table) => table.id.equals(merchantId))).go();
    });
  }
}

class _AmountTotals {
  const _AmountTotals({required this.count, required this.amount});

  final int count;
  final int amount;
}
