import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/ledger_mismatch_exception.dart';
import '../../../core/domain/ledger_type.dart';
import '../../../core/utils/date_only.dart';
import '../../ledger/data/active_record_query.dart';

class PaymentRepository {
  PaymentRepository(this.database);

  final AppDatabase database;

  Future<Payment> create({
    required int merchantId,
    required int amount,
    required LedgerType ledgerType,
    String? description,
    String? receiptPath,
    DateTime? transactionDate,
  }) async {
    await _requireMerchantLedger(merchantId, ledgerType);
    _validatePayment(amount, receiptPath);
    final actualDate = transactionDate ?? DateOnly.today();
    _validateTransactionDate(actualDate);
    final now = DateTime.now().toUtc().toIso8601String();
    return database
        .into(database.payments)
        .insertReturning(
          PaymentsCompanion.insert(
            merchantId: merchantId,
            amount: amount,
            description: Value(
              description == null || description.trim().isEmpty
                  ? null
                  : description.trim(),
            ),
            receiptPath: Value(receiptPath),
            createdAt: now,
            transactionDate: Value(DateOnly.toStorage(actualDate)),
            updatedAt: now,
          ),
        );
  }

  Future<Payment> update({
    required int id,
    required int amount,
    required LedgerType ledgerType,
    String? description,
    String? receiptPath,
    bool updateReceiptPath = false,
    DateTime? transactionDate,
  }) async {
    await _requirePaymentLedger(id, ledgerType);
    if (updateReceiptPath) _validatePayment(amount, receiptPath);
    if (!updateReceiptPath && amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'Amount must be positive');
    }
    if (transactionDate != null) _validateTransactionDate(transactionDate);
    final now = DateTime.now().toUtc().toIso8601String();
    final updated =
        await (database.update(database.payments)..where(
              (table) =>
                  table.id.equals(id) &
                  ActiveRecordQuery.paymentIsActive(table),
            ))
            .write(
              PaymentsCompanion(
                amount: Value(amount),
                description: Value(
                  description == null || description.trim().isEmpty
                      ? null
                      : description.trim(),
                ),
                receiptPath: updateReceiptPath
                    ? Value(receiptPath)
                    : Value.absent(),
                transactionDate: transactionDate == null
                    ? const Value.absent()
                    : Value(DateOnly.toStorage(transactionDate)),
                updatedAt: Value(now),
              ),
            );
    if (updated != 1) {
      throw StateError('Payment does not exist or is archived');
    }
    return (database.select(database.payments)..where(
          (table) =>
              table.id.equals(id) & ActiveRecordQuery.paymentIsActive(table),
        ))
        .getSingle();
  }

  Future<void> delete(int id, {required LedgerType ledgerType}) async {
    await _requirePaymentLedger(id, ledgerType);
    final deleted =
        await (database.delete(database.payments)..where(
              (table) =>
                  table.id.equals(id) &
                  ActiveRecordQuery.paymentIsActive(table),
            ))
            .go();
    if (deleted != 1) {
      throw StateError('Payment does not exist or is archived');
    }
  }

  Future<List<Payment>> forMerchant(
    int merchantId, {
    required LedgerType ledgerType,
  }) => ActiveRecordQuery.payments(
    database,
    ledgerType: ledgerType,
    merchantId: merchantId,
  );

  Future<bool> isReceiptUsed(
    String receiptPath, {
    required LedgerType ledgerType,
    int? excludeId,
  }) async {
    // Receipt names are scoped by ledger through their owning merchant.
    final payments = await (database.select(
      database.payments,
    )..where((table) => table.receiptPath.equals(receiptPath))).get();
    for (final payment in payments) {
      if (payment.id == excludeId) continue;
      final merchant =
          await (database.select(database.merchants)
                ..where((table) => table.id.equals(payment.merchantId)))
              .getSingleOrNull();
      if (merchant?.ledgerType == ledgerType.databaseName) return true;
    }
    return false;
  }

  Future<List<Payment>> getAll({required LedgerType ledgerType}) =>
      ActiveRecordQuery.payments(database, ledgerType: ledgerType);

  Future<Payment?> getById(int id, {required LedgerType ledgerType}) async {
    final query =
        database.select(database.payments).join([
          innerJoin(
            database.merchants,
            database.merchants.id.equalsExp(database.payments.merchantId),
          ),
        ])..where(
          database.payments.id.equals(id) &
              database.merchants.ledgerType.equals(ledgerType.databaseName),
        );
    final row = await query.getSingleOrNull();
    return row?.readTable(database.payments);
  }

  /// Cross-ledger lookup used only to derive a transaction's merchant ledger.
  /// Presentation routes must not use this to read records as a ledger default.
  Future<Payment?> getByIdAcrossLedgers(int id) => (database.select(
    database.payments,
  )..where((table) => table.id.equals(id))).getSingleOrNull();

  Future<int> total({required LedgerType ledgerType}) async {
    final payments = await ActiveRecordQuery.payments(
      database,
      ledgerType: ledgerType,
    );
    return payments.fold<int>(0, (sum, payment) => sum + payment.amount);
  }

  Future<void> _requireMerchantLedger(
    int merchantId,
    LedgerType ledgerType,
  ) async {
    final merchant = await (database.select(
      database.merchants,
    )..where((table) => table.id.equals(merchantId))).getSingleOrNull();
    if (merchant == null) {
      throw StateError('Merchant not found in ledger');
    }
    if (merchant.ledgerType != ledgerType.databaseName) {
      throw LedgerMismatchException(
        recordType: 'merchant',
        recordId: merchantId,
        expectedLedger: ledgerType,
      );
    }
  }

  Future<void> _requirePaymentLedger(int id, LedgerType ledgerType) async {
    final payment = await (database.select(
      database.payments,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
    if (payment == null) throw StateError('Payment not found');
    final merchant = await (database.select(
      database.merchants,
    )..where((table) => table.id.equals(payment.merchantId))).getSingleOrNull();
    if (merchant?.ledgerType != ledgerType.databaseName) {
      throw LedgerMismatchException(
        recordType: 'payment',
        recordId: id,
        expectedLedger: ledgerType,
      );
    }
  }

  void _validatePayment(int amount, String? receiptPath) {
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'Amount must be positive');
    }
    if (receiptPath != null &&
        (receiptPath.isEmpty ||
            receiptPath == '.' ||
            receiptPath == '..' ||
            receiptPath.contains('/') ||
            receiptPath.contains('\\'))) {
      throw ArgumentError.value(
        receiptPath,
        'receiptPath',
        'Receipt path must be a relative filename',
      );
    }
  }

  void _validateTransactionDate(DateTime date) {
    if (DateOnly.isFuture(date)) {
      throw ArgumentError.value(
        date,
        'transactionDate',
        'Date cannot be future',
      );
    }
  }
}
