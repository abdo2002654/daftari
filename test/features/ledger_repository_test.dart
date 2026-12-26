import 'dart:io';

import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/core/utils/date_only.dart';
import 'package:daftari/core/utils/money.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/debts/domain/debt_item.dart';
import 'package:daftari/features/merchants/data/merchant_repository.dart';
import 'package:daftari/features/payments/data/payment_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daftari/core/domain/ledger_type.dart';

void main() {
  late AppDatabase database;
  late MerchantRepository merchants;
  late DebtRepository debts;
  late PaymentRepository payments;
  Directory? migrationDirectory;

  setUp(() {
    migrationDirectory = null;
    database = AppDatabase(NativeDatabase.memory());
    merchants = MerchantRepository(database);
    debts = DebtRepository(database);
    payments = PaymentRepository(database);
  });

  test('debt amount and items remain atomic and equal', () async {
    final merchant = await merchants.create('Items Store', ledgerType: LedgerType.payable);
    final items = [
      const DebtItemInput(name: 'Tea', quantityMilli: 2500, unitPrice: 333),
      const DebtItemInput(name: 'Sugar', quantityMilli: 1000, unitPrice: 200),
    ];
    final debt = await debts.create(
      merchantId: merchant.id,
      amount: 1033,
      items: items, ledgerType: LedgerType.payable);
    expect(
      (await debts.getItemsForDebt(
        debt.id,
      )).fold<int>(0, (sum, item) => sum + item.lineTotal),
      debt.amount,
    );

    await expectLater(
      debts.create(merchantId: merchant.id, amount: 1000, items: items, ledgerType: LedgerType.payable),
      throwsArgumentError,
    );
    expect((await debts.forMerchant(merchant.id, ledgerType: LedgerType.payable)).map((item) => item.id), [
      debt.id,
    ]);

    await database.customStatement('''
      CREATE TRIGGER reject_debt_item_insert
      BEFORE INSERT ON debt_items
      BEGIN
        SELECT RAISE(ABORT, 'test insert failure');
      END
    ''');
    await expectLater(
      debts.update(
        id: debt.id,
        amount: 200,
        items: const [
          DebtItemInput(name: 'Coffee', quantityMilli: 1000, unitPrice: 200),
        ], ledgerType: LedgerType.payable),
      throwsA(anything),
    );
    final unchanged = await debts.getById(debt.id, ledgerType: LedgerType.payable);
    expect(unchanged?.amount, 1033);
    expect((await debts.getItemsForDebt(debt.id)).map((item) => item.name), [
      'Tea',
      'Sugar',
    ]);
  });

  test('product suggestions deduplicate and rank merchant items first', () async {
    final merchant = await merchants.create('Current Store', ledgerType: LedgerType.payable);
    final otherMerchant = await merchants.create('Other Store', ledgerType: LedgerType.payable);
    final currentCoffee = await debts.create(
      merchantId: merchant.id,
      amount: 100,
      items: const [
        DebtItemInput(name: 'Coffee', quantityMilli: 1000, unitPrice: 100),
      ], ledgerType: LedgerType.payable);
    await debts.create(
      merchantId: merchant.id,
      amount: 200,
      items: const [
        DebtItemInput(
          name: 'Coffee beans',
          quantityMilli: 1000,
          unitPrice: 200,
        ),
      ], ledgerType: LedgerType.payable);
    await debts.create(
      merchantId: otherMerchant.id,
      amount: 300,
      items: const [
        DebtItemInput(name: 'coffee', quantityMilli: 1000, unitPrice: 300),
      ], ledgerType: LedgerType.payable);
    await database.customStatement(
      "UPDATE debts SET archived_at = 'archived' WHERE id = ${currentCoffee.id}",
    );

    final suggestions = await debts.suggestItems(
      query: 'COF',
      merchantId: merchant.id, ledgerType: LedgerType.payable);

    expect(suggestions.map((item) => item.name), ['Coffee beans', 'Coffee']);
    expect(suggestions.last.unitPrice, 100);
  });

  tearDown(() async {
    await database.close();
    final directory = migrationDirectory;
    if (directory != null && await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  test('debt and payment updates affect the calculated balance', () async {
    final merchant = await merchants.create('Balance Store', ledgerType: LedgerType.payable);
    final debt = await debts.create(merchantId: merchant.id, amount: 100, ledgerType: LedgerType.payable);
    final payment = await payments.create(merchantId: merchant.id, amount: 30, ledgerType: LedgerType.payable);

    expect(await merchants.balanceFor(merchant.id, ledgerType: LedgerType.payable), 70);

    await debts.update(id: debt.id, amount: 150, ledgerType: LedgerType.payable);
    await payments.update(id: payment.id, amount: 50, ledgerType: LedgerType.payable);
    expect(await merchants.balanceFor(merchant.id, ledgerType: LedgerType.payable), 100);
  });

  test('deleting a debt does not delete payments', () async {
    final merchant = await merchants.create('Timeline Store', ledgerType: LedgerType.payable);
    final debt = await debts.create(merchantId: merchant.id, amount: 100, ledgerType: LedgerType.payable);
    await payments.create(merchantId: merchant.id, amount: 40, ledgerType: LedgerType.payable);

    await debts.delete(debt.id, ledgerType: LedgerType.payable);

    expect(await debts.forMerchant(merchant.id, ledgerType: LedgerType.payable), isEmpty);
    expect(await payments.forMerchant(merchant.id, ledgerType: LedgerType.payable), hasLength(1));
    expect(await merchants.balanceFor(merchant.id, ledgerType: LedgerType.payable), -40);
  });

  test(
    'version 1 database upgrade preserves debts and validates zero amounts',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'daftari-migration-',
      );
      migrationDirectory = directory;
      final file = File('${directory.path}\\legacy.sqlite');
      await database.close();
      database = AppDatabase(
        NativeDatabase(
          file,
          setup: (database) {
            database.execute('''
            CREATE TABLE merchants (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              normalized_name TEXT NOT NULL UNIQUE,
              created_at TEXT NOT NULL
            )
          ''');
            database.execute('''
            CREATE TABLE debts (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              merchant_id INTEGER NOT NULL REFERENCES merchants (id),
              amount INTEGER NOT NULL CHECK (amount > 0),
              description TEXT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
            database.execute('''
            CREATE TABLE payments (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              merchant_id INTEGER NOT NULL REFERENCES merchants (id),
              amount INTEGER NOT NULL CHECK (amount > 0),
              description TEXT NULL,
              receipt_path TEXT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
            database.execute(
              "INSERT INTO merchants VALUES (1, 'Legacy Store', 'legacy store', 'now')",
            );
            database.execute(
              "INSERT INTO debts VALUES (1, 1, 25, 'Old debt', '2026-03-04T10:00:00Z', '2026-03-04T10:00:00Z')",
            );
            database.execute('PRAGMA user_version = 1');
          },
        ),
      );

      final debtRepository = DebtRepository(database);
      final legacyDebts = await debtRepository.getAll(ledgerType: LedgerType.payable);
      expect(legacyDebts.single.amount, 25);
      expect(
        await debtRepository.getItemsForDebt(legacyDebts.single.id),
        isEmpty,
      );

      await expectLater(
        debtRepository.create(merchantId: 1, amount: 0, ledgerType: LedgerType.payable),
        throwsArgumentError,
      );
    },
  );

  test(
    'payment amount, description, and receipt path can be updated',
    () async {
      final merchant = await merchants.create('Receipt Store', ledgerType: LedgerType.payable);
      final payment = await payments.create(
        merchantId: merchant.id,
        amount: 25,
        description: 'Old',
        receiptPath: 'old.jpg', ledgerType: LedgerType.payable);

      final updated = await payments.update(
        id: payment.id,
        amount: 45,
        description: 'Updated',
        receiptPath: 'new.jpg',
        updateReceiptPath: true, ledgerType: LedgerType.payable);

      expect(updated.amount, 45);
      expect(updated.description, 'Updated');
      expect(updated.receiptPath, 'new.jpg');
    },
  );

  test(
    'unknown debts need a description while payments stay positive',
    () async {
      final merchant = await merchants.create('Validation Store', ledgerType: LedgerType.payable);
      await expectLater(
        debts.create(merchantId: merchant.id, amount: 0, ledgerType: LedgerType.payable),
        throwsArgumentError,
      );
      final unknownDebt = await debts.create(
        merchantId: merchant.id,
        amount: 0,
        description: 'Price not known yet', ledgerType: LedgerType.payable);
      expect(unknownDebt.amount, 0);
      expect(unknownDebt.description, 'Price not known yet');
      await expectLater(
        payments.create(merchantId: merchant.id, amount: 0, ledgerType: LedgerType.payable),
        throwsArgumentError,
      );
      await expectLater(
        debts.create(merchantId: merchant.id, amount: -1, ledgerType: LedgerType.payable),
        throwsArgumentError,
      );
      await expectLater(
        debts.update(id: unknownDebt.id, amount: 0, description: '  ', ledgerType: LedgerType.payable),
        throwsArgumentError,
      );
      await expectLater(
        payments.create(merchantId: merchant.id, amount: -10, ledgerType: LedgerType.payable),
        throwsArgumentError,
      );
      await expectLater(
        payments.create(
          merchantId: merchant.id,
          amount: 10,
          receiptPath: 'C:\\receipts\\receipt.jpg', ledgerType: LedgerType.payable),
        throwsArgumentError,
      );
    },
  );

  test(
    'version 2 migration keeps legacy records and makes receipt paths safe',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'daftari-v2-migration-',
      );
      migrationDirectory = directory;
      final file = File('${directory.path}\\legacy.sqlite');
      await database.close();
      database = AppDatabase(
        NativeDatabase(
          file,
          setup: (database) {
            database.execute('''
            CREATE TABLE merchants (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              normalized_name TEXT NOT NULL UNIQUE,
              created_at TEXT NOT NULL
            )
          ''');
            database.execute('''
            CREATE TABLE debts (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              merchant_id INTEGER NOT NULL REFERENCES merchants (id),
              amount INTEGER NOT NULL CHECK (amount >= 0),
              description TEXT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
            database.execute('''
            CREATE TABLE payments (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              merchant_id INTEGER NOT NULL REFERENCES merchants (id),
              amount INTEGER NOT NULL,
              description TEXT NULL,
              receipt_path TEXT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
            database.execute(
              "INSERT INTO merchants VALUES (1, 'Legacy Store', 'legacy store', '2026-03-01T10:00:00Z')",
            );
            database.execute(
              "INSERT INTO debts VALUES (1, 1, 0, 'Legacy zero', '2026-03-04T10:00:00Z', '2026-03-04T10:00:00Z')",
            );
            database.execute(
              "INSERT INTO payments VALUES (1, 1, 0, 'Legacy zero payment', NULL, '2026-03-04T11:00:00Z', '2026-03-04T11:00:00Z')",
            );
            database.execute(
              "INSERT INTO payments VALUES (2, 1, 50, 'Legacy payment', 'C:\\\\old-app\\\\receipts\\\\proof.jpg', '2026-03-05T11:00:00Z', '2026-03-05T11:00:00Z')",
            );
            database.execute('PRAGMA user_version = 2');
          },
        ),
      );

      final migratedDebts = await DebtRepository(database).getAll(ledgerType: LedgerType.payable);
      final migratedPayments = await PaymentRepository(database).getAll(ledgerType: LedgerType.payable);
      expect(migratedDebts.single.amount, 0);
      expect(migratedDebts.single.createdAt, '2026-03-04T10:00:00Z');
      expect(migratedDebts.single.transactionDate, '2026-03-04');
      expect(migratedPayments, hasLength(2));
      expect(
        migratedPayments.singleWhere((payment) => payment.id == 1).amount,
        0,
      );
      final migratedPayment = migratedPayments.singleWhere(
        (payment) => payment.id == 2,
      );
      expect(migratedPayment.amount, 50);
      expect(migratedPayment.receiptPath, 'proof.jpg');
      expect(migratedPayment.transactionDate, '2026-03-05');

      final migratedMerchants = MerchantRepository(database);
      await migratedMerchants.create('LEGACY STORE', ledgerType: LedgerType.payable);
      expect(await migratedMerchants.getAll(ledgerType: LedgerType.payable), hasLength(2));
    },
  );

  test('version 4 migration adds SDG currency and preserves records', () async {
    final directory = await Directory.systemTemp.createTemp(
      'daftari-v5-migration-',
    );
    migrationDirectory = directory;
    final file = File('${directory.path}\\legacy-v4.sqlite');
    await database.close();
    database = AppDatabase(
      NativeDatabase(
        file,
        setup: (database) {
          database.execute('''
            CREATE TABLE merchants (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              normalized_name TEXT NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');
          database.execute('''
            CREATE TABLE debts (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              merchant_id INTEGER NOT NULL REFERENCES merchants (id),
              amount INTEGER NOT NULL CHECK (amount >= 0),
              description TEXT NULL,
              created_at TEXT NOT NULL,
              transaction_date TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
          database.execute('''
            CREATE TABLE payments (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              merchant_id INTEGER NOT NULL REFERENCES merchants (id),
              amount INTEGER NOT NULL CHECK (amount >= 0),
              description TEXT NULL,
              receipt_path TEXT NULL,
              created_at TEXT NOT NULL,
              transaction_date TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
          database.execute(
            "INSERT INTO merchants VALUES (1, 'Currency Store', 'currency store', '2026-03-01T10:00:00Z')",
          );
          database.execute(
            "INSERT INTO debts VALUES (1, 1, 100, 'Migrated debt', '2026-03-01T10:00:00Z', '2026-03-01', '2026-03-01T10:00:00Z')",
          );
          database.execute(
            "INSERT INTO payments VALUES (1, 1, 40, 'Migrated payment', NULL, '2026-03-02T10:00:00Z', '2026-03-02', '2026-03-02T10:00:00Z')",
          );
          database.execute('PRAGMA user_version = 4');
        },
      ),
    );

    final migratedDebt = (await DebtRepository(database).getAll(ledgerType: LedgerType.payable)).single;
    final migratedPayment = (await PaymentRepository(database).getAll(ledgerType: LedgerType.payable)).single;
    expect(migratedDebt.amount, 100);
    expect(migratedDebt.description, 'Migrated debt');
    expect(migratedPayment.amount, 40);
    expect(migratedPayment.description, 'Migrated payment');

    final debtCurrency = await database
        .customSelect('SELECT currency FROM debts WHERE id = 1')
        .getSingle();
    final paymentCurrency = await database
        .customSelect('SELECT currency FROM payments WHERE id = 1')
        .getSingle();
    expect(debtCurrency.read<String>('currency'), 'SDG');
    expect(paymentCurrency.read<String>('currency'), 'SDG');
    expect(migratedDebt.archiveBatchId, isNull);
    expect(migratedDebt.archivedAt, isNull);
    expect(migratedPayment.archiveBatchId, isNull);
    expect(migratedPayment.archivedAt, isNull);
  });

  test('version 5 migration preserves populated records as active', () async {
    final directory = await Directory.systemTemp.createTemp(
      'daftari-v5-archive-migration-',
    );
    migrationDirectory = directory;
    final file = File('${directory.path}\\legacy-v5.sqlite');
    await database.close();
    database = AppDatabase(
      NativeDatabase(
        file,
        setup: (database) {
          database.execute('''
            CREATE TABLE merchants (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              normalized_name TEXT NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');
          database.execute('''
            CREATE TABLE debts (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              merchant_id INTEGER NOT NULL REFERENCES merchants (id),
              amount INTEGER NOT NULL CHECK (amount >= 0),
              description TEXT NULL,
              created_at TEXT NOT NULL,
              transaction_date TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              currency TEXT NOT NULL DEFAULT 'SDG'
            )
          ''');
          database.execute('''
            CREATE TABLE payments (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              merchant_id INTEGER NOT NULL REFERENCES merchants (id),
              amount INTEGER NOT NULL CHECK (amount >= 0),
              description TEXT NULL,
              receipt_path TEXT NULL,
              created_at TEXT NOT NULL,
              transaction_date TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              currency TEXT NOT NULL DEFAULT 'SDG'
            )
          ''');
          database.execute(
            "INSERT INTO merchants VALUES (1, 'Archive Migration Store', 'archive migration store', '2026-03-01T10:00:00Z')",
          );
          database.execute(
            "INSERT INTO debts VALUES (1, 1, 100, 'Existing debt', '2026-03-01T10:00:00Z', '2026-03-01', '2026-03-01T10:00:00Z', 'SDG')",
          );
          database.execute(
            "INSERT INTO payments VALUES (1, 1, 40, 'Existing payment', 'proof.jpg', '2026-03-02T10:00:00Z', '2026-03-02', '2026-03-02T10:00:00Z', 'SDG')",
          );
          database.execute('PRAGMA user_version = 5');
        },
      ),
    );

    final migratedDebt = (await DebtRepository(database).getAll(ledgerType: LedgerType.payable)).single;
    final migratedPayment = (await PaymentRepository(database).getAll(ledgerType: LedgerType.payable)).single;
    expect(migratedDebt.amount, 100);
    expect(migratedDebt.description, 'Existing debt');
    expect(migratedDebt.archiveBatchId, isNull);
    expect(migratedDebt.archivedAt, isNull);
    expect(migratedPayment.amount, 40);
    expect(migratedPayment.receiptPath, 'proof.jpg');
    expect(migratedPayment.archiveBatchId, isNull);
    expect(migratedPayment.archivedAt, isNull);
    expect(await MerchantRepository(database).balanceFor(1, ledgerType: LedgerType.payable), 60);

    final version = await database
        .customSelect('PRAGMA user_version')
        .getSingle();
    expect(version.read<int>('user_version'), AppDatabase.schemaVersionNumber);
    final indexes = await database
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' AND name IN ('idx_debts_merchant_archive_batch', 'idx_payments_merchant_archive_batch')",
        )
        .get();
    expect(indexes, hasLength(2));
  });

  test('repository stores and retrieves 15-digit amounts', () async {
    final merchant = await merchants.create('Large Amount Store', ledgerType: LedgerType.payable);
    const amount = 123456789012345;
    final debt = await debts.create(merchantId: merchant.id, amount: amount, ledgerType: LedgerType.payable);
    final payment = await payments.create(
      merchantId: merchant.id,
      amount: amount, ledgerType: LedgerType.payable);

    expect(debt.amount, amount);
    expect(payment.amount, amount);
    expect(Money.format(debt.amount), 'SDG 123,456,789,012,345');
    expect(await merchants.balanceFor(merchant.id, ledgerType: LedgerType.payable), 0);
  });

  test(
    'transaction dates default to today and update without changing entry time',
    () async {
      final merchant = await merchants.create('Date Store', ledgerType: LedgerType.payable);
      final debt = await debts.create(
        merchantId: merchant.id,
        amount: 100,
        transactionDate: DateTime(2026, 3, 1), ledgerType: LedgerType.payable);
      final debtCreatedAt = debt.createdAt;
      expect(debt.transactionDate, '2026-03-01');

      final updatedDebt = await debts.update(
        id: debt.id,
        amount: 120,
        transactionDate: DateTime(2026, 3, 2), ledgerType: LedgerType.payable);
      expect(updatedDebt.createdAt, debtCreatedAt);
      expect(updatedDebt.transactionDate, '2026-03-02');

      final payment = await payments.create(
        merchantId: merchant.id,
        amount: 20, ledgerType: LedgerType.payable);
      expect(payment.transactionDate, DateOnly.toStorage(DateOnly.today()));
      final updatedPayment = await payments.update(
        id: payment.id,
        amount: 30,
        transactionDate: DateTime(2026, 3, 3), ledgerType: LedgerType.payable);
      expect(updatedPayment.createdAt, payment.createdAt);
      expect(updatedPayment.transactionDate, '2026-03-03');

      final tomorrow = DateOnly.today().add(const Duration(days: 1));
      await expectLater(
        debts.create(
          merchantId: merchant.id,
          amount: 10,
          transactionDate: tomorrow, ledgerType: LedgerType.payable),
        throwsArgumentError,
      );
    },
  );

  test('repository lists sort by transaction date descending', () async {
    final merchant = await merchants.create('Date Order Store', ledgerType: LedgerType.payable);
    final newerTransaction = await debts.create(
      merchantId: merchant.id,
      amount: 20,
      transactionDate: DateTime(2026, 3, 2), ledgerType: LedgerType.payable);
    final olderTransaction = await debts.create(
      merchantId: merchant.id,
      amount: 10,
      transactionDate: DateTime(2026, 3, 1), ledgerType: LedgerType.payable);

    final ordered = await debts.forMerchant(merchant.id, ledgerType: LedgerType.payable);
    expect(ordered.map((debt) => debt.id), [
      newerTransaction.id,
      olderTransaction.id,
    ]);
  });
}
