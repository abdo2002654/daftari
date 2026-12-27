import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/ledger_type.dart';

class StatsMonthValues {
  const StatsMonthValues({
    required this.creditSales,
    required this.collections,
    required this.debtTaken,
    required this.paymentsMade,
  });

  final int creditSales;
  final int collections;
  final int debtTaken;
  final int paymentsMade;
}

class StatsMonthPoint {
  const StatsMonthPoint({
    required this.year,
    required this.month,
    required this.creditSales,
    required this.collections,
  });

  final int year;
  final int month;
  final int creditSales;
  final int collections;
}

class StatsTopMerchant {
  const StatsTopMerchant({
    required this.id,
    required this.name,
    required this.balance,
  });

  final int id;
  final String name;
  final int balance;
}

class StatsOverdueCustomer {
  const StatsOverdueCustomer({
    required this.id,
    required this.name,
    required this.balance,
  });

  final int id;
  final String name;
  final int balance;
}

class StatsRepository {
  StatsRepository(this.database);

  final AppDatabase database;

  Future<int> netFor(LedgerType ledger) async {
    final rows = await database
        .customSelect(
          '''
      SELECT m.id,
             COALESCE((SELECT SUM(d.amount) FROM debts d
               WHERE d.merchant_id = m.id AND d.archive_batch_id IS NULL), 0)
             - COALESCE((SELECT SUM(p.amount) FROM payments p
               WHERE p.merchant_id = m.id AND p.archive_batch_id IS NULL), 0) AS balance
      FROM merchants m
      WHERE m.ledger_type = ?
      ''',
          variables: [Variable.withString(ledger.databaseName)],
        )
        .get();
    return rows.fold<int>(0, (sum, row) => sum + row.read<int>('balance'));
  }

  Future<StatsMonthValues> monthValues(DateTime month) async {
    final prefix =
        '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}';
    Future<int> sum(String table, String ledger) async {
      final row = await database
          .customSelect(
            '''
        SELECT COALESCE(SUM(t.amount), 0) AS amount
        FROM $table t
        JOIN merchants m ON m.id = t.merchant_id
        WHERE m.ledger_type = ? AND t.archive_batch_id IS NULL
          AND substr(t.transaction_date, 1, 7) = ?
        ''',
            variables: [
              Variable.withString(ledger),
              Variable.withString(prefix),
            ],
          )
          .getSingle();
      return row.read<int>('amount');
    }

    return StatsMonthValues(
      creditSales: await sum('debts', 'receivable'),
      collections: await sum('payments', 'receivable'),
      debtTaken: await sum('debts', 'payable'),
      paymentsMade: await sum('payments', 'payable'),
    );
  }

  Future<List<StatsMonthPoint>> sixMonthPoints(DateTime now) async {
    final points = <StatsMonthPoint>[];
    for (var offset = 5; offset >= 0; offset--) {
      final date = DateTime(now.year, now.month - offset, 1);
      final values = await monthValues(date);
      points.add(
        StatsMonthPoint(
          year: date.year,
          month: date.month,
          creditSales: values.creditSales,
          collections: values.collections,
        ),
      );
    }
    return points;
  }

  Future<List<StatsTopMerchant>> topMerchants(
    LedgerType ledger, {
    int limit = 5,
  }) async {
    final rows = await database
        .customSelect(
          '''
      SELECT m.id, m.name,
             COALESCE((SELECT SUM(d.amount) FROM debts d
               WHERE d.merchant_id = m.id AND d.archive_batch_id IS NULL), 0)
             - COALESCE((SELECT SUM(p.amount) FROM payments p
               WHERE p.merchant_id = m.id AND p.archive_batch_id IS NULL), 0) AS balance
      FROM merchants m
      WHERE m.ledger_type = ?
      HAVING balance > 0
      ORDER BY balance DESC, m.name ASC
      LIMIT ?
      ''',
          variables: [
            Variable.withString(ledger.databaseName),
            Variable.withInt(limit),
          ],
        )
        .get();
    return [
      for (final row in rows)
        StatsTopMerchant(
          id: row.read<int>('id'),
          name: row.read<String>('name'),
          balance: row.read<int>('balance'),
        ),
    ];
  }

  Future<List<StatsOverdueCustomer>> overdueCustomers(
    DateTime now, {
    int days = 30,
  }) async {
    final cutoff = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: days));
    final cutoffText =
        '${cutoff.year.toString().padLeft(4, '0')}-${cutoff.month.toString().padLeft(2, '0')}-${cutoff.day.toString().padLeft(2, '0')}';
    final rows = await database
        .customSelect(
          '''
      SELECT m.id, m.name,
             COALESCE((SELECT SUM(d.amount) FROM debts d
               WHERE d.merchant_id = m.id AND d.archive_batch_id IS NULL), 0)
             - COALESCE((SELECT SUM(p.amount) FROM payments p
               WHERE p.merchant_id = m.id AND p.archive_batch_id IS NULL), 0) AS balance,
             (SELECT MAX(p.transaction_date) FROM payments p
               WHERE p.merchant_id = m.id AND p.archive_batch_id IS NULL) AS latest_collection,
             (SELECT MAX(d.transaction_date) FROM debts d
               WHERE d.merchant_id = m.id AND d.archive_batch_id IS NULL) AS latest_sale
      FROM merchants m
      WHERE m.ledger_type = 'receivable'
      HAVING balance > 0
         AND ((latest_collection IS NULL AND (latest_sale IS NULL OR latest_sale < ?))
              OR (latest_collection IS NOT NULL AND latest_collection < ?))
      ORDER BY balance DESC, m.name ASC
      ''',
          variables: [
            Variable.withString(cutoffText),
            Variable.withString(cutoffText),
          ],
        )
        .get();
    return [
      for (final row in rows)
        StatsOverdueCustomer(
          id: row.read<int>('id'),
          name: row.read<String>('name'),
          balance: row.read<int>('balance'),
        ),
    ];
  }
}
