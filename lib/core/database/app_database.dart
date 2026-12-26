import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class Merchants extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get normalizedName => text()();
  TextColumn get createdAt => text()();
  TextColumn get ledgerType => text()
      .withDefault(const Constant('payable'))
      .check(
        const CustomExpression("ledger_type IN ('payable', 'receivable')"),
      )();
  TextColumn get phone => text().nullable()();
}

@DataClassName('ArchiveBatch')
class ArchiveBatches extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get merchantId => integer().references(Merchants, #id)();
  TextColumn get archivedAt => text()();
  IntColumn get recordCount => integer()();
  IntColumn get totalAmount => integer()();
  TextColumn get firstTransactionDate => text()();
  TextColumn get lastTransactionDate => text()();
}

class Debts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get merchantId => integer().references(Merchants, #id)();
  IntColumn get archiveBatchId =>
      integer().nullable().references(ArchiveBatches, #id)();
  TextColumn get archivedAt => text().nullable()();
  IntColumn get amount =>
      integer().check(const CustomExpression('amount >= 0'))();
  TextColumn get description => text().nullable()();
  TextColumn get createdAt => text()();
  TextColumn get transactionDate => text().withDefault(const Constant(''))();
  TextColumn get updatedAt => text()();
  TextColumn get currency => text().withDefault(const Constant('SDG'))();
}

class DebtItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get debtId =>
      integer().references(Debts, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get name => text()();
  TextColumn get normalizedName => text()();
  IntColumn get quantityMilli => integer()();
  IntColumn get unitPrice => integer()();
  IntColumn get lineTotal => integer()();
  TextColumn get createdAt => text()();
}

class Payments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get merchantId => integer().references(Merchants, #id)();
  IntColumn get archiveBatchId =>
      integer().nullable().references(ArchiveBatches, #id)();
  TextColumn get archivedAt => text().nullable()();
  IntColumn get amount =>
      integer().check(const CustomExpression('amount >= 0'))();
  TextColumn get description => text().nullable()();
  TextColumn get receiptPath => text().nullable()();
  TextColumn get createdAt => text()();
  TextColumn get transactionDate => text().withDefault(const Constant(''))();
  TextColumn get updatedAt => text()();
  TextColumn get currency => text().withDefault(const Constant('SDG'))();
}

@DriftDatabase(tables: [Merchants, ArchiveBatches, Debts, DebtItems, Payments])
class AppDatabase extends _$AppDatabase {
  static const int schemaVersionNumber = 8;

  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => schemaVersionNumber;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
        await customStatement('PRAGMA busy_timeout = 5000');
      },
      onCreate: (m) async {
        await m.createAll();
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_merchants_normalized_name '
          'ON merchants (normalized_name)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_merchants_ledger_type '
          'ON merchants (ledger_type)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_debts_merchant_created '
          'ON debts (merchant_id, created_at)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_payments_merchant_created '
          'ON payments (merchant_id, created_at)',
        );
        await _createTransactionDateIndexes();
        await _createArchiveIndexes();
        await _createDebtItemIndexes();
      },
      onUpgrade: (m, from, to) async {
        if (from < 1) {
          await m.createAll();
        }
        if (from == 1) {
          await customStatement('''
            CREATE TABLE debts_new (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              merchant_id INTEGER NOT NULL REFERENCES merchants (id),
              amount INTEGER NOT NULL CHECK (amount >= 0),
              description TEXT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
          await customStatement('''
            INSERT INTO debts_new (
              id, merchant_id, amount, description, created_at, updated_at
            )
            SELECT id, merchant_id, amount, description, created_at, updated_at
            FROM debts
          ''');
          await customStatement('DROP TABLE debts');
          await customStatement('ALTER TABLE debts_new RENAME TO debts');
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_debts_merchant_created '
            'ON debts (merchant_id, created_at)',
          );
        }
        if (from < 3) {
          await _migrateToVersion3();
        }
        if (from < 4) {
          await _migrateToVersion4(m);
        }
        if (from < 5) {
          await m.addColumn(debts, debts.currency);
          await m.addColumn(payments, payments.currency);
          await customStatement(
            "UPDATE debts SET currency = 'SDG' WHERE currency IS NULL OR currency = ''",
          );
          await customStatement(
            "UPDATE payments SET currency = 'SDG' WHERE currency IS NULL OR currency = ''",
          );
        }
        if (from < 6) {
          await m.createTable(archiveBatches);
          await m.addColumn(debts, debts.archiveBatchId);
          await m.addColumn(debts, debts.archivedAt);
          await m.addColumn(payments, payments.archiveBatchId);
          await m.addColumn(payments, payments.archivedAt);
          await _createArchiveIndexes();
        }
        if (from < 7) {
          await m.createTable(debtItems);
          await _createDebtItemIndexes();
        }
        if (from < 8) {
          await m.addColumn(merchants, merchants.ledgerType);
          await m.addColumn(merchants, merchants.phone);
          await customStatement(
            "UPDATE merchants SET ledger_type = 'payable' "
            "WHERE ledger_type IS NULL OR ledger_type NOT IN ('payable', 'receivable')",
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_merchants_ledger_type '
            'ON merchants (ledger_type)',
          );
        }
      },
    );
  }

  Future<void> _migrateToVersion4(Migrator migrator) async {
    await migrator.addColumn(debts, debts.transactionDate);
    await migrator.addColumn(payments, payments.transactionDate);
    await customStatement(
      'UPDATE debts SET transaction_date = substr(created_at, 1, 10)',
    );
    await customStatement(
      'UPDATE payments SET transaction_date = substr(created_at, 1, 10)',
    );
    await _createTransactionDateIndexes();
  }

  Future<void> _createTransactionDateIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_debts_merchant_transaction_date_created '
      'ON debts (merchant_id, transaction_date, created_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_payments_merchant_transaction_date_created '
      'ON payments (merchant_id, transaction_date, created_at)',
    );
  }

  Future<void> _createArchiveIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_debts_merchant_archive_batch '
      'ON debts (merchant_id, archive_batch_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_payments_merchant_archive_batch '
      'ON payments (merchant_id, archive_batch_id)',
    );
  }

  Future<void> _createDebtItemIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_debt_items_debt_id '
      'ON debt_items (debt_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_debt_items_normalized_name '
      'ON debt_items (normalized_name)',
    );
  }

  Future<void> _migrateToVersion3() async {
    await customStatement('PRAGMA defer_foreign_keys = ON');
    await customStatement('DROP INDEX IF EXISTS idx_merchants_normalized_name');
    await customStatement('DROP INDEX IF EXISTS idx_debts_merchant_created');
    await customStatement('DROP INDEX IF EXISTS idx_payments_merchant_created');

    await customStatement('''
      CREATE TABLE merchants_new (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        normalized_name TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await customStatement('''
      INSERT INTO merchants_new (id, name, normalized_name, created_at)
      SELECT id, name, normalized_name, created_at FROM merchants
    ''');
    await customStatement('''
      CREATE TABLE debts_new (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        merchant_id INTEGER NOT NULL REFERENCES merchants_new (id),
        amount INTEGER NOT NULL CHECK (amount >= 0),
        description TEXT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await customStatement('''
      INSERT INTO debts_new (
        id, merchant_id, amount, description, created_at, updated_at
      )
      SELECT id, merchant_id, amount, description, created_at, updated_at
      FROM debts
    ''');
    await customStatement('''
      CREATE TABLE payments_new (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        merchant_id INTEGER NOT NULL REFERENCES merchants_new (id),
        amount INTEGER NOT NULL CHECK (amount >= 0),
        description TEXT NULL,
        receipt_path TEXT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await customStatement('''
      INSERT INTO payments_new (
        id, merchant_id, amount, description, receipt_path, created_at, updated_at
      )
      SELECT id, merchant_id, amount, description, receipt_path, created_at, updated_at
      FROM payments
    ''');

    await customStatement('DROP TABLE payments');
    await customStatement('DROP TABLE debts');
    await customStatement('DROP TABLE merchants');
    await customStatement('ALTER TABLE merchants_new RENAME TO merchants');
    await customStatement('ALTER TABLE debts_new RENAME TO debts');
    await customStatement('ALTER TABLE payments_new RENAME TO payments');

    final receiptRows = await customSelect(
      'SELECT id, receipt_path FROM payments WHERE receipt_path IS NOT NULL',
    ).get();
    for (final row in receiptRows) {
      final receiptPath = row.read<String>('receipt_path');
      final fileName = receiptPath.replaceAll('\\', '/').split('/').last;
      if (fileName.isNotEmpty && fileName != receiptPath) {
        await customStatement(
          'UPDATE payments SET receipt_path = ? WHERE id = ?',
          [fileName, row.read<int>('id')],
        );
      }
    }

    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_merchants_normalized_name '
      'ON merchants (normalized_name)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_debts_merchant_created '
      'ON debts (merchant_id, created_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_payments_merchant_created '
      'ON payments (merchant_id, created_at)',
    );
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, 'daftari.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
