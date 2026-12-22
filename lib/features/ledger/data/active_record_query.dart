import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

abstract final class ActiveRecordQuery {
  static Expression<bool> debtIsActive($DebtsTable table) =>
      table.archiveBatchId.isNull();

  static Expression<bool> paymentIsActive($PaymentsTable table) =>
      table.archiveBatchId.isNull();

  static bool containsDebt(Debt debt) => debt.archiveBatchId == null;

  static bool containsPayment(Payment payment) =>
      payment.archiveBatchId == null;

  static Future<List<Debt>> debts(AppDatabase database, {int? merchantId}) {
    final query = database.select(database.debts)
      ..where(
        (table) =>
            debtIsActive(table) &
            (merchantId == null
                ? const Constant(true)
                : table.merchantId.equals(merchantId)),
      );
    query.orderBy([
      (table) => OrderingTerm(
        expression: table.transactionDate,
        mode: OrderingMode.desc,
      ),
      (table) =>
          OrderingTerm(expression: table.createdAt, mode: OrderingMode.desc),
      (table) => OrderingTerm(expression: table.id, mode: OrderingMode.desc),
    ]);
    return query.get();
  }

  static Future<List<Payment>> payments(
    AppDatabase database, {
    int? merchantId,
  }) {
    final query = database.select(database.payments)
      ..where(
        (table) =>
            paymentIsActive(table) &
            (merchantId == null
                ? const Constant(true)
                : table.merchantId.equals(merchantId)),
      );
    query.orderBy([
      (table) => OrderingTerm(
        expression: table.transactionDate,
        mode: OrderingMode.desc,
      ),
      (table) =>
          OrderingTerm(expression: table.createdAt, mode: OrderingMode.desc),
      (table) => OrderingTerm(expression: table.id, mode: OrderingMode.desc),
    ]);
    return query.get();
  }

  static int merchantCount({
    required Iterable<Debt> debts,
    required Iterable<Payment> payments,
  }) {
    return {
      for (final debt in debts)
        if (containsDebt(debt)) debt.merchantId,
      for (final payment in payments)
        if (containsPayment(payment)) payment.merchantId,
    }.length;
  }
}
