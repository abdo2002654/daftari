import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/date_only.dart';
import '../../../core/utils/merchant_normalizer.dart';
import '../../ledger/data/active_record_query.dart';
import '../domain/debt_item.dart';

class DebtRepository {
  DebtRepository(this.database);

  final AppDatabase database;

  Future<Debt> create({
    required int merchantId,
    required int amount,
    String? description,
    DateTime? transactionDate,
    List<DebtItemInput> items = const [],
  }) async {
    final actualDate = transactionDate ?? DateOnly.today();
    _validateTransactionDate(actualDate);
    final now = DateTime.now().toUtc().toIso8601String();
    return database.transaction(() async {
      _validateDebt(amount, description, items: items);
      final debt = await database
          .into(database.debts)
          .insertReturning(
            DebtsCompanion.insert(
              merchantId: merchantId,
              amount: amount,
              description: Value(
                description == null || description.trim().isEmpty
                    ? null
                    : description.trim(),
              ),
              createdAt: now,
              transactionDate: Value(DateOnly.toStorage(actualDate)),
              updatedAt: now,
            ),
          );
      await _replaceItems(debt.id, items, now);
      return debt;
    });
  }

  Future<Debt> update({
    required int id,
    required int amount,
    String? description,
    DateTime? transactionDate,
    List<DebtItemInput>? items,
  }) async {
    if (transactionDate != null) _validateTransactionDate(transactionDate);
    final now = DateTime.now().toUtc().toIso8601String();
    return database.transaction(() async {
      final itemsToPersist = items ?? [
        for (final item in await getItemsForDebt(id))
          DebtItemInput(
            name: item.name,
            quantityMilli: item.quantityMilli,
            unitPrice: item.unitPrice,
          ),
      ];
      _validateDebt(amount, description, items: itemsToPersist);
      final updated =
          await (database.update(database.debts)..where(
                (table) =>
                    table.id.equals(id) & ActiveRecordQuery.debtIsActive(table),
              ))
              .write(
                DebtsCompanion(
                  amount: Value(amount),
                  description: Value(
                    description == null || description.trim().isEmpty
                        ? null
                        : description.trim(),
                  ),
                  transactionDate: transactionDate == null
                      ? const Value.absent()
                      : Value(DateOnly.toStorage(transactionDate)),
                  updatedAt: Value(now),
                ),
              );
      if (updated != 1) {
        throw StateError('Debt does not exist or is archived');
      }
      if (items != null) {
        await (database.delete(
          database.debtItems,
        )..where((table) => table.debtId.equals(id))).go();
        await _replaceItems(id, items, now);
      }
      return (database.select(database.debts)..where(
            (table) =>
                table.id.equals(id) & ActiveRecordQuery.debtIsActive(table),
          ))
          .getSingle();
    });
  }

  Future<void> delete(int id) async {
    final deleted =
        await (database.delete(database.debts)..where(
              (table) =>
                  table.id.equals(id) & ActiveRecordQuery.debtIsActive(table),
            ))
            .go();
    if (deleted != 1) {
      throw StateError('Debt does not exist or is archived');
    }
  }

  Future<List<Debt>> forMerchant(int merchantId) =>
      ActiveRecordQuery.debts(database, merchantId: merchantId);

  Future<List<Debt>> getAll() => ActiveRecordQuery.debts(database);

  Future<Debt?> getById(int id) => (database.select(
    database.debts,
  )..where((table) => table.id.equals(id))).getSingleOrNull();

  Future<List<DebtItem>> getItemsForDebt(int debtId) => (database.select(
    database.debtItems,
  )..where((table) => table.debtId.equals(debtId))
    ..orderBy([(table) => OrderingTerm(expression: table.position)])).get();

  Future<List<DebtItemSuggestion>> suggestItems({
    required String query,
    required int merchantId,
    int limit = 5,
  }) async {
    final normalizedQuery = MerchantNormalizer.normalize(query);
    if (normalizedQuery.isEmpty || limit <= 0) return const [];
    final rows = await database
        .customSelect(
          '''
          WITH ranked_items AS (
            SELECT
              items.name,
              items.unit_price,
              items.normalized_name,
              debts.merchant_id,
              items.created_at,
              ROW_NUMBER() OVER (
                PARTITION BY items.normalized_name
                ORDER BY
                  CASE WHEN debts.merchant_id = ? THEN 0 ELSE 1 END,
                  items.created_at DESC,
                  items.id DESC
              ) AS product_rank
            FROM debt_items AS items
            JOIN debts ON debts.id = items.debt_id
            WHERE items.normalized_name LIKE ?
          )
          SELECT name, unit_price
          FROM ranked_items
          WHERE product_rank = 1
          ORDER BY
            CASE WHEN merchant_id = ? THEN 0 ELSE 1 END,
            created_at DESC
          LIMIT ?
          ''',
          variables: [
            Variable.withInt(merchantId),
            Variable.withString('%$normalizedQuery%'),
            Variable.withInt(merchantId),
            Variable.withInt(limit),
          ],
          readsFrom: {database.debtItems, database.debts},
        )
        .get();
    return [
      for (final row in rows)
        DebtItemSuggestion(
          name: row.read<String>('name'),
          unitPrice: row.read<int>('unit_price'),
        ),
    ];
  }

  Future<int> total() async {
    final debts = await ActiveRecordQuery.debts(database);
    return debts.fold<int>(0, (sum, debt) => sum + debt.amount);
  }

  void _validateDebt(
    int amount,
    String? description, {
    required List<DebtItemInput> items,
  }) {
    final itemTotal = DebtItemCalculator.total(items);
    if (items.isNotEmpty && (amount <= 0 || amount != itemTotal)) {
      throw ArgumentError.value(amount, 'amount', 'Must equal item total');
    }
    if (amount < 0 ||
        (amount == 0 && (description == null || description.trim().isEmpty))) {
      throw ArgumentError.value(
        amount,
        'amount',
        'A positive amount or a description is required',
      );
    }
  }

  Future<void> _replaceItems(
    int debtId,
    List<DebtItemInput> items,
    String createdAt,
  ) async {
    for (var index = 0; index < items.length; index++) {
      final item = items[index];
      await database
          .into(database.debtItems)
          .insert(
            DebtItemsCompanion.insert(
              debtId: debtId,
              position: index,
              name: item.name.trim(),
              normalizedName: MerchantNormalizer.normalize(item.name),
              quantityMilli: item.quantityMilli,
              unitPrice: item.unitPrice,
              lineTotal: item.lineTotal,
              createdAt: createdAt,
            ),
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
