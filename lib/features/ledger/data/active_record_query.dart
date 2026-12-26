import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/ledger_type.dart';

abstract final class ActiveRecordQuery {
  static Expression<bool> debtIsActive($DebtsTable table) =>
      table.archiveBatchId.isNull();

  static Expression<bool> paymentIsActive($PaymentsTable table) =>
      table.archiveBatchId.isNull();

  static bool containsDebt(Debt debt) => debt.archiveBatchId == null;

  static bool containsPayment(Payment payment) =>
      payment.archiveBatchId == null;

  static Future<List<Debt>> debts(
    AppDatabase database, {
    required LedgerType ledgerType,
    int? merchantId,
  }) {
    final query =
        database.select(database.debts).join([
          innerJoin(
            database.merchants,
            database.merchants.id.equalsExp(database.debts.merchantId),
          ),
        ])..where(
          debtIsActive(database.debts) &
              database.merchants.ledgerType.equals(ledgerType.databaseName) &
              (merchantId == null
                  ? const Constant(true)
                  : database.debts.merchantId.equals(merchantId)),
        );
    query.orderBy([
      OrderingTerm(
        expression: database.debts.transactionDate,
        mode: OrderingMode.desc,
      ),
      OrderingTerm(
        expression: database.debts.createdAt,
        mode: OrderingMode.desc,
      ),
      OrderingTerm(expression: database.debts.id, mode: OrderingMode.desc),
    ]);
    return query.map((row) => row.readTable(database.debts)).get();
  }

  static Future<List<Payment>> payments(
    AppDatabase database, {
    required LedgerType ledgerType,
    int? merchantId,
  }) {
    final query =
        database.select(database.payments).join([
          innerJoin(
            database.merchants,
            database.merchants.id.equalsExp(database.payments.merchantId),
          ),
        ])..where(
          paymentIsActive(database.payments) &
              database.merchants.ledgerType.equals(ledgerType.databaseName) &
              (merchantId == null
                  ? const Constant(true)
                  : database.payments.merchantId.equals(merchantId)),
        );
    query.orderBy([
      OrderingTerm(
        expression: database.payments.transactionDate,
        mode: OrderingMode.desc,
      ),
      OrderingTerm(
        expression: database.payments.createdAt,
        mode: OrderingMode.desc,
      ),
      OrderingTerm(expression: database.payments.id, mode: OrderingMode.desc),
    ]);
    return query.map((row) => row.readTable(database.payments)).get();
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
