import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/date_only.dart';
import '../../ledger/data/active_record_query.dart';

class PaymentRepository {
  PaymentRepository(this.database);

  final AppDatabase database;

  Future<Payment> create({
    required int merchantId,
    required int amount,
    String? description,
    String? receiptPath,
    DateTime? transactionDate,
  }) async {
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
    String? description,
    String? receiptPath,
    bool updateReceiptPath = false,
    DateTime? transactionDate,
  }) async {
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

  Future<void> delete(int id) async {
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

  Future<List<Payment>> forMerchant(int merchantId) =>
      ActiveRecordQuery.payments(database, merchantId: merchantId);

  Future<bool> isReceiptUsed(String receiptPath, {int? excludeId}) async {
    final payments = await (database.select(
      database.payments,
    )..where((table) => table.receiptPath.equals(receiptPath))).get();
    return payments.any((payment) => payment.id != excludeId);
  }

  Future<List<Payment>> getAll() => ActiveRecordQuery.payments(database);

  Future<Payment?> getById(int id) => (database.select(
    database.payments,
  )..where((table) => table.id.equals(id))).getSingleOrNull();

  Future<int> total() async {
    final payments = await ActiveRecordQuery.payments(database);
    return payments.fold<int>(0, (sum, payment) => sum + payment.amount);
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
