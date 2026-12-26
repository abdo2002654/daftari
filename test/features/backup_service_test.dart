import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/core/di/service_locator.dart';
import 'package:daftari/features/archive/data/archive_repository.dart';
import 'package:daftari/features/backup/data/backup_service.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/debts/domain/debt_item.dart';
import 'package:daftari/features/merchants/data/merchant_repository.dart';
import 'package:daftari/features/payments/data/payment_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daftari/core/domain/ledger_type.dart';

void main() {
  late Directory documents;
  late File databaseFile;
  late AppDatabase database;
  late BackupService backupService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    documents = await Directory.systemTemp.createTemp('daftari-backup-test-');
    databaseFile = File(p.join(documents.path, 'daftari.sqlite'));
    database = AppDatabase(NativeDatabase(databaseFile));
    await database.select(database.merchants).get();
    backupService = BackupService(
      documentsDirectory: documents,
      database: database,
    );
  });

  tearDown(() async {
    await database.close();
    if (await documents.exists()) {
      await documents.delete(recursive: true);
    }
  });

  test('backup reminder is due when absent or older than seven days', () async {
    final now = DateTime.utc(2025, 1, 10);
    expect(await backupService.isBackupReminderDue(now: now), isTrue);

    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(
      BackupService.lastSuccessfulBackupKey,
      now.subtract(const Duration(days: 7)).millisecondsSinceEpoch,
    );
    expect(await backupService.isBackupReminderDue(now: now), isFalse);

    await preferences.setInt(
      BackupService.lastSuccessfulBackupKey,
      now
          .subtract(const Duration(days: 7, milliseconds: 1))
          .millisecondsSinceEpoch,
    );
    expect(await backupService.isBackupReminderDue(now: now), isTrue);
  });

  test(
    'successful local backup records its timestamp and schema version',
    () async {
      final backupPath = await backupService.createLocalBackup();
      final preferences = await SharedPreferences.getInstance();
      expect(
        preferences.getInt(BackupService.lastSuccessfulBackupKey),
        isNotNull,
      );

      final archive = ZipDecoder().decodeBytes(
        await File(backupPath).readAsBytes(),
        verify: true,
      );
      final manifest =
          jsonDecode(utf8.decode(archive.findFile('manifest.json')!.content))
              as Map<String, dynamic>;
      expect(manifest['formatVersion'], 4);
      expect(manifest['schemaVersion'], AppDatabase.schemaVersionNumber);
    },
  );

  test(
    'corrupt backup leaves the current database open and unchanged',
    () async {
      final merchant = await MerchantRepository(
        database,
      ).create('Current Store', ledgerType: LedgerType.payable);
      final corruptFile = File(p.join(documents.path, 'corrupt.zip'));
      await corruptFile.writeAsBytes([1, 2, 3, 4]);

      await expectLater(
        backupService.restoreFromFile(corruptFile),
        throwsA(
          isA<BackupFormatException>().having(
            (error) => error.reason,
            'reason',
            BackupFailureReason.invalidFormat,
          ),
        ),
      );
      expect(
        (await MerchantRepository(database).getAll(ledgerType: LedgerType.payable)).single.id,
        merchant.id,
      );
    },
  );

  test('unsupported database schema leaves current data untouched', () async {
    final merchant = await MerchantRepository(database).create('Current Store', ledgerType: LedgerType.payable);
    final archive = Archive()
      ..addFile(
        ArchiveFile(
          'database/daftari.sqlite',
          await databaseFile.length(),
          await databaseFile.readAsBytes(),
        ),
      )
      ..addFile(
        ArchiveFile.bytes(
          'manifest.json',
          Uint8List.fromList(
            utf8.encode(
              jsonEncode({
                'appVersion': '1.0.0+1',
                'formatVersion': 1,
                'schemaVersion': 999,
                'files': ['database/daftari.sqlite'],
              }),
            ),
          ),
        ),
      );
    final unsupportedFile = File(p.join(documents.path, 'unsupported.zip'));
    await unsupportedFile.writeAsBytes(ZipEncoder().encode(archive));

    await expectLater(
      backupService.restoreFromFile(unsupportedFile),
      throwsA(
        isA<BackupFormatException>().having(
          (error) => error.reason,
          'reason',
          BackupFailureReason.unsupportedSchema,
        ),
      ),
    );
    expect(
      (await MerchantRepository(database).getAll(ledgerType: LedgerType.payable)).single.id,
      merchant.id,
    );
  });

  test(
    'interrupted restore recovers the protected database and receipts',
    () async {
      final merchant = await MerchantRepository(
        database,
      ).create('Original Store', ledgerType: LedgerType.payable);
      await DebtRepository(
        database,
      ).create(merchantId: merchant.id, amount: 125, ledgerType: LedgerType.payable);
      final receipts = Directory(p.join(documents.path, 'receipts'));
      await receipts.create();
      final receipt = File(p.join(receipts.path, 'receipt.jpg'));
      await receipt.writeAsBytes([9, 8, 7]);
      await database.close();

      const id = '123456789';
      final protection = Directory(
        p.join(documents.path, '.restore-protection-$id'),
      );
      await protection.create();
      await databaseFile.copy(p.join(protection.path, 'daftari.sqlite'));
      final protectedReceipts = Directory(p.join(protection.path, 'receipts'));
      await protectedReceipts.create();
      await receipt.copy(p.join(protectedReceipts.path, 'receipt.jpg'));

      await databaseFile.writeAsBytes([0, 0, 0, 0]);
      await receipt.writeAsBytes([1, 1, 1]);
      await File(
        p.join(documents.path, '.daftari-restore-journal.json'),
      ).writeAsString(
        jsonEncode({
          'version': 1,
          'id': id,
          'state': 'prepared',
          'databaseExisted': true,
          'receiptsExisted': true,
        }),
        flush: true,
      );

      await backupService.recoverInterruptedRestore();
      database = AppDatabase(NativeDatabase(databaseFile));
      final restoredMerchant = (await MerchantRepository(
        database,
      ).getAll(ledgerType: LedgerType.payable)).single;
      expect(restoredMerchant.name, 'Original Store');
      expect((await DebtRepository(database).getAll(ledgerType: LedgerType.payable)).single.amount, 125);
      expect(await receipt.readAsBytes(), [9, 8, 7]);
      expect(
        await File(
          p.join(documents.path, '.daftari-restore-journal.json'),
        ).exists(),
        isFalse,
      );
    },
  );

  test(
    'round-trip restore preserves database rows and receipt images',
    () async {
      final merchants = MerchantRepository(database);
      final debts = DebtRepository(database);
      final payments = PaymentRepository(database);
      final merchant = await merchants.create('Round Trip Store', ledgerType: LedgerType.payable);
      await debts.create(
        merchantId: merchant.id,
        amount: 750,
        description: 'Original debt',
        items: const [
          DebtItemInput(name: 'Tea', quantityMilli: 2500, unitPrice: 300),
        ], ledgerType: LedgerType.payable);
      final receipts = Directory(p.join(documents.path, 'receipts'));
      await receipts.create();
      final receipt = File(p.join(receipts.path, 'receipt.jpg'));
      await receipt.writeAsBytes([2, 4, 6, 8]);
      await payments.create(
        merchantId: merchant.id,
        amount: 200,
        description: 'Original payment',
        receiptPath: 'receipt.jpg', ledgerType: LedgerType.payable);

      final backupPath = await backupService.createLocalBackup();
      await merchants.create('Temporary Store', ledgerType: LedgerType.payable);
      await receipt.writeAsBytes([1, 1, 1]);

      final generationBeforeRestore = databaseGeneration.value;
      await backupService.restoreFromFile(File(backupPath));
      expect(databaseGeneration.value, generationBeforeRestore + 1);
      database = AppDatabase(NativeDatabase(databaseFile));

      final restoredMerchants = await MerchantRepository(database).getAll(ledgerType: LedgerType.payable);
      expect(restoredMerchants.map((item) => item.name), ['Round Trip Store']);
      final restoredDebts = await DebtRepository(database).getAll(ledgerType: LedgerType.payable);
      expect(restoredDebts.single.amount, 750);
      expect(restoredDebts.single.description, 'Original debt');
      final restoredItems = await DebtRepository(
        database,
      ).getItemsForDebt(restoredDebts.single.id);
      expect(restoredItems.map((item) => item.name), ['Tea']);
      expect(restoredItems.single.lineTotal, 750);
      final restoredPayments = await PaymentRepository(database).getAll(ledgerType: LedgerType.payable);
      expect(restoredPayments.single.receiptPath, 'receipt.jpg');
      expect(restoredPayments.single.description, 'Original payment');
      expect(await receipt.readAsBytes(), [2, 4, 6, 8]);
    },
  );

  test('backup and restore preserve archived batches and receipts', () async {
    final merchant = await MerchantRepository(
      database,
    ).create('Archived Backup Store', ledgerType: LedgerType.payable);
    await DebtRepository(database).create(
      merchantId: merchant.id,
      amount: 125,
      description: 'Archived debt',
      transactionDate: DateTime(2020, 8, 1), ledgerType: LedgerType.payable);
    final receipts = Directory(p.join(documents.path, 'receipts'));
    await receipts.create();
    final receipt = File(p.join(receipts.path, 'archived.jpg'));
    await receipt.writeAsBytes([3, 5, 7, 9]);
    final payment = await PaymentRepository(database).create(
      merchantId: merchant.id,
      amount: 125,
      description: 'Archived payment',
      receiptPath: 'archived.jpg',
      transactionDate: DateTime(2020, 8, 2), ledgerType: LedgerType.payable);
    final archive = ArchiveRepository(database);
    final preview = await archive.previewSettlement(
      merchantId: merchant.id,
      paymentId: payment.id, ledgerType: LedgerType.payable);
    final batch = await archive.archiveSettlement(preview!, ledgerType: LedgerType.payable);
    final backupPath = await backupService.createLocalBackup();

    await archive.restoreBatch(batch.id, ledgerType: LedgerType.payable);
    await MerchantRepository(database).create('Temporary Store', ledgerType: LedgerType.payable);
    await receipt.writeAsBytes([0, 0, 0]);

    await backupService.restoreFromFile(File(backupPath));
    database = AppDatabase(NativeDatabase(databaseFile));

    final restoredBatch = await database.select(database.archiveBatches).get();
    final restoredDebt = await database.select(database.debts).get();
    final restoredPayment = await database.select(database.payments).get();
    expect(restoredBatch, hasLength(1));
    expect(restoredBatch.single.id, batch.id);
    expect(restoredDebt.single.archiveBatchId, batch.id);
    expect(restoredDebt.single.archivedAt, isNotNull);
    expect(restoredPayment.single.archiveBatchId, batch.id);
    expect(restoredPayment.single.receiptPath, 'archived.jpg');
    expect(
      await DebtRepository(database).getAll(ledgerType: LedgerType.payable),
      isEmpty,
      reason: 'Archived debts are not returned by active record queries',
    );
    expect(await receipt.readAsBytes(), [3, 5, 7, 9]);
  });

  test('restore migrates a version 5 backup and keeps its rows active', () async {
    final legacyFile = File(p.join(documents.path, 'legacy-v5.sqlite'));
    final legacyDatabase = AppDatabase(
      NativeDatabase(
        legacyFile,
        enableMigrations: false,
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
            "INSERT INTO merchants VALUES (1, 'Legacy Backup Store', 'legacy backup store', '2020-09-01T10:00:00Z')",
          );
          database.execute(
            "INSERT INTO debts VALUES (1, 1, 75, 'Legacy debt', '2020-09-01T10:00:00Z', '2020-09-01', '2020-09-01T10:00:00Z', 'SDG')",
          );
          database.execute(
            "INSERT INTO payments VALUES (1, 1, 25, 'Legacy payment', NULL, '2020-09-02T10:00:00Z', '2020-09-02', '2020-09-02T10:00:00Z', 'SDG')",
          );
          database.execute('PRAGMA user_version = 5');
        },
      ),
    );
    await legacyDatabase.customSelect('PRAGMA user_version').getSingle();
    await legacyDatabase.close();

    final oldBackup = Archive()
      ..addFile(
        ArchiveFile(
          'database/daftari.sqlite',
          await legacyFile.length(),
          await legacyFile.readAsBytes(),
        ),
      )
      ..addFile(
        ArchiveFile.bytes(
          'manifest.json',
          Uint8List.fromList(
            utf8.encode(
              jsonEncode({
                'appVersion': '1.0.0+1',
                'formatVersion': 1,
                'schemaVersion': 5,
                'files': ['database/daftari.sqlite'],
              }),
            ),
          ),
        ),
      );
    final oldBackupFile = File(p.join(documents.path, 'old-v5-backup.zip'));
    await oldBackupFile.writeAsBytes(ZipEncoder().encode(oldBackup));

    await backupService.restoreFromFile(oldBackupFile);
    database = AppDatabase(NativeDatabase(databaseFile));

    final debt = (await DebtRepository(database).getAll(ledgerType: LedgerType.payable)).single;
    final payment = (await PaymentRepository(database).getAll(ledgerType: LedgerType.payable)).single;
    expect(debt.amount, 75);
    expect(debt.archiveBatchId, isNull);
    expect(debt.archivedAt, isNull);
    expect(payment.amount, 25);
    expect(payment.archiveBatchId, isNull);
    expect(payment.archivedAt, isNull);
    expect(await ArchiveRepository(database).batchCount(ledgerType: LedgerType.payable), 0);
    final version = await database
        .customSelect('PRAGMA user_version')
        .getSingle();
    expect(version.read<int>('user_version'), AppDatabase.schemaVersionNumber);
  });
}
