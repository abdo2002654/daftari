import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/database/app_database.dart';
import '../../../core/di/service_locator.dart';

enum BackupFailureReason {
  invalidFormat,
  unsupportedSchema,
  integrityFailure,
  restoreFailure,
  recoveryRequired,
  noFileSelected,
}

class BackupFormatException implements Exception {
  const BackupFormatException(
    this.message, {
    this.reason = BackupFailureReason.invalidFormat,
  });

  final String message;
  final BackupFailureReason reason;

  @override
  String toString() => message;
}

class BackupService {
  BackupService({Directory? documentsDirectory, AppDatabase? database})
    : _documentsDirectory = documentsDirectory,
      _databaseOverride = database;

  static const lastSuccessfulBackupKey = 'last_successful_backup_epoch_ms';
  static const reminderInterval = Duration(days: 7);
  static const _journalFileName = '.daftari-restore-journal.json';
  static const _commitMarkerFileName = '.daftari-restore-commit.json';

  final Directory? _documentsDirectory;
  final AppDatabase? _databaseOverride;

  Future<Directory> _getDocumentsDirectory() async =>
      _documentsDirectory ?? await getApplicationDocumentsDirectory();

  Future<bool> isBackupReminderDue({DateTime? now}) async {
    final preferences = await SharedPreferences.getInstance();
    final timestamp = preferences.getInt(lastSuccessfulBackupKey);
    if (timestamp == null) return true;
    final lastBackup = DateTime.fromMillisecondsSinceEpoch(
      timestamp,
      isUtc: true,
    );
    return lastBackup.isBefore(
      (now ?? DateTime.now()).toUtc().subtract(reminderInterval),
    );
  }

  Future<String> createBackup() async {
    final backupPath = await createLocalBackup();
    await SharePlus.instance.share(
      ShareParams(files: [XFile(backupPath)], subject: 'Daftari backup'),
    );
    return backupPath;
  }

  Future<String> createLocalBackup() async {
    final directory = await _getDocumentsDirectory();
    final databaseFile = File(p.join(directory.path, 'daftari.sqlite'));
    if (!await databaseFile.exists()) {
      throw const BackupFormatException('Database is missing');
    }

    final archive = Archive();
    archive.addFile(
      ArchiveFile(
        'database/daftari.sqlite',
        await databaseFile.length(),
        await databaseFile.readAsBytes(),
      ),
    );

    final receiptsDirectory = Directory(p.join(directory.path, 'receipts'));
    final includedFiles = <String>['database/daftari.sqlite'];
    if (await receiptsDirectory.exists()) {
      await for (final entity in receiptsDirectory.list(followLinks: false)) {
        if (entity is File) {
          final name = p.basename(entity.path);
          if (!_isSafeReceiptFileName(name)) continue;
          final archivePath = 'receipts/$name';
          archive.addFile(
            ArchiveFile(
              archivePath,
              await entity.length(),
              await entity.readAsBytes(),
            ),
          );
          includedFiles.add(archivePath);
        }
      }
    }

    final manifest = {
      'appVersion': '1.0.0+1',
      'formatVersion': 3,
      'schemaVersion': AppDatabase.schemaVersionNumber,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'files': includedFiles,
    };
    archive.addFile(
      ArchiveFile.bytes(
        'manifest.json',
        Uint8List.fromList(utf8.encode(jsonEncode(manifest))),
      ),
    );

    final zipBytes = ZipEncoder().encode(
      archive,
      level: DeflateLevel.bestCompression,
    );
    try {
      ZipDecoder().decodeBytes(zipBytes, verify: true);
    } catch (error) {
      throw BackupFormatException(
        'Unable to verify generated backup: $error',
        reason: BackupFailureReason.integrityFailure,
      );
    }

    final timestamp = DateTime.now().toUtc().toIso8601String().replaceAll(
      ':',
      '-',
    );
    final backupFile = File(
      p.join(directory.path, 'daftari-backup-$timestamp.zip'),
    );
    await backupFile.writeAsBytes(zipBytes, flush: true);
    if (!await backupFile.exists() ||
        await backupFile.length() != zipBytes.length) {
      throw const BackupFormatException(
        'Generated backup file is incomplete',
        reason: BackupFailureReason.integrityFailure,
      );
    }

    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(
      lastSuccessfulBackupKey,
      DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    return backupFile.path;
  }

  Future<bool> restoreBackup() async {
    final selectedFile = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    if (selectedFile == null) return false;
    final selectedPath = selectedFile.path;
    if (selectedPath == null) {
      throw const BackupFormatException('Invalid backup file');
    }
    await restoreFromFile(File(selectedPath));
    return true;
  }

  Future<void> restoreFromFile(File backupFile) async {
    final documents = await _getDocumentsDirectory();
    if (await File(p.join(documents.path, _journalFileName)).exists() ||
        await File(p.join(documents.path, _commitMarkerFileName)).exists()) {
      throw const BackupFormatException(
        'An interrupted restore must be recovered before restoring again',
        reason: BackupFailureReason.recoveryRequired,
      );
    }
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final stage = Directory(p.join(documents.path, '.restore-stage-$id'));
    final protection = Directory(
      p.join(documents.path, '.restore-protection-$id'),
    );
    final currentDatabase = File(p.join(documents.path, 'daftari.sqlite'));
    var databaseClosed = false;
    var journalWritten = false;
    var committed = false;
    AppDatabase? verificationDatabase;

    try {
      await stage.create(recursive: true);
      await _stageAndValidateBackup(backupFile, stage);

      await _closeCurrentDatabase();
      databaseClosed = true;
      final databaseExisted = await currentDatabase.exists();
      final receiptsDirectory = Directory(p.join(documents.path, 'receipts'));
      final receiptsExisted = await receiptsDirectory.exists();
      await _createProtectionCopy(
        currentDatabase: currentDatabase,
        receiptsDirectory: receiptsDirectory,
        protection: protection,
      );
      await _writeJournal(
        documents,
        id: id,
        state: 'prepared',
        databaseExisted: databaseExisted,
        receiptsExisted: receiptsExisted,
      );
      journalWritten = true;

      await _installStagedFiles(documents, stage, id);
      verificationDatabase = await _openCurrentDatabase(currentDatabase);
      await _validateDatabase(
        verificationDatabase,
        receiptsDirectory: receiptsDirectory,
        closeAfterValidation: false,
      );

      if (_databaseOverride != null) {
        await verificationDatabase.close();
        verificationDatabase = null;
      }

      await _writeCommitMarker(documents, id);
      committed = true;
      try {
        await _cleanupRestoreArtifacts(documents, id);
        await File(p.join(documents.path, _journalFileName)).delete();
        await File(p.join(documents.path, _commitMarkerFileName)).delete();
      } catch (error, stackTrace) {
        stderr.writeln('Backup cleanup will retry at startup: $error');
        stderr.writeln(stackTrace);
      }
      databaseGeneration.value++;
    } catch (error, stackTrace) {
      if (verificationDatabase != null) {
        try {
          await verificationDatabase.close();
        } catch (closeError, closeStackTrace) {
          stderr.writeln(
            'Could not close staged restore database: $closeError',
          );
          stderr.writeln(closeStackTrace);
        }
      }

      if (journalWritten && !committed) {
        try {
          await recoverInterruptedRestore();
        } catch (recoveryError, recoveryStackTrace) {
          stderr.writeln('Restore recovery failed: $recoveryError');
          stderr.writeln(recoveryStackTrace);
          throw const BackupFormatException(
            'Restore failed and recovery is pending',
            reason: BackupFailureReason.recoveryRequired,
          );
        }
      }

      if (databaseClosed && _databaseOverride == null) {
        await _resetDatabaseLocator();
      }
      if (error is BackupFormatException) rethrow;
      stderr.writeln('Restore failed: $error');
      stderr.writeln(stackTrace);
      throw const BackupFormatException(
        'Restore failed; existing data was preserved',
        reason: BackupFailureReason.restoreFailure,
      );
    } finally {
      if (await stage.exists()) {
        try {
          await stage.delete(recursive: true);
        } catch (error, stackTrace) {
          stderr.writeln('Could not clean restore staging files: $error');
          stderr.writeln(stackTrace);
        }
      }
    }
  }

  Future<void> recoverInterruptedRestore() async {
    final documents = await _getDocumentsDirectory();
    final journalFile = File(p.join(documents.path, _journalFileName));
    final commitMarker = File(
      p.join(documents.path, _commitMarkerFileName),
    );
    if (!await journalFile.exists()) {
      if (await commitMarker.exists()) await commitMarker.delete();
      return;
    }

    Map<String, dynamic> journal;
    try {
      journal =
          jsonDecode(await journalFile.readAsString()) as Map<String, dynamic>;
    } catch (error) {
      throw BackupFormatException(
        'Restore recovery journal is invalid: $error',
        reason: BackupFailureReason.recoveryRequired,
      );
    }
    final id = journal['id'];
    final databaseExisted = journal['databaseExisted'];
    final receiptsExisted = journal['receiptsExisted'];
    if (journal['version'] != 1 ||
        id is! String ||
        !RegExp(r'^\d+$').hasMatch(id) ||
        databaseExisted is! bool ||
        receiptsExisted is! bool) {
      throw const BackupFormatException(
        'Restore recovery journal is invalid',
        reason: BackupFailureReason.recoveryRequired,
      );
    }

    var committed = false;
    if (await commitMarker.exists()) {
      try {
        final marker =
            jsonDecode(await commitMarker.readAsString())
                as Map<String, dynamic>;
        committed = marker['version'] == 1 && marker['id'] == id;
      } catch (error, stackTrace) {
        stderr.writeln('Restore commit marker is invalid: $error');
        stderr.writeln(stackTrace);
        committed = false;
      }
    }
    if (!committed) {
      await _restoreProtectionCopy(
        documents,
        id: id,
        databaseExisted: databaseExisted,
        receiptsExisted: receiptsExisted,
      );
    }
    await _cleanupRestoreArtifacts(documents, id);
    await journalFile.delete();
    if (await commitMarker.exists()) await commitMarker.delete();
  }

  Future<void> _stageAndValidateBackup(File backupFile, Directory stage) async {
    final Uint8List zipBytes;
    try {
      zipBytes = await backupFile.readAsBytes();
    } catch (error) {
      throw BackupFormatException(
        'Could not read backup file: $error',
        reason: BackupFailureReason.invalidFormat,
      );
    }

    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(zipBytes, verify: true);
    } catch (error) {
      throw BackupFormatException(
        'Backup archive is corrupt: $error',
        reason: BackupFailureReason.invalidFormat,
      );
    }

    final manifestEntry = archive.findFile('manifest.json');
    if (manifestEntry == null) {
      throw const BackupFormatException('Backup manifest is missing');
    }
    final Map<String, dynamic> manifest;
    try {
      manifest =
          jsonDecode(utf8.decode(manifestEntry.content))
              as Map<String, dynamic>;
    } catch (error) {
      throw BackupFormatException('Invalid backup manifest: $error');
    }
    if (manifest['appVersion'] is! String) {
      throw const BackupFormatException('Unsupported backup format');
    }

    final databaseEntry = archive.findFile('database/daftari.sqlite');
    if (databaseEntry == null) {
      throw const BackupFormatException('Database is missing from backup');
    }
    final databaseBytes = Uint8List.fromList(databaseEntry.content);
    if (!_hasSqliteHeader(databaseBytes)) {
      throw const BackupFormatException(
        'Backup database is invalid',
        reason: BackupFailureReason.integrityFailure,
      );
    }
    final databaseVersion = ByteData.sublistView(
      databaseBytes,
    ).getUint32(60, Endian.big);
    final formatVersion = manifest['formatVersion'];
    final declaredSchema = manifest['schemaVersion'];
    if (formatVersion == null) {
      if (declaredSchema != 1) {
        throw const BackupFormatException(
          'Unsupported backup schema',
          reason: BackupFailureReason.unsupportedSchema,
        );
      }
    } else if ((formatVersion != 1 &&
            formatVersion != 2 &&
            formatVersion != 3) ||
        declaredSchema is! int ||
        declaredSchema != databaseVersion) {
      throw const BackupFormatException(
        'Unsupported or inconsistent backup schema',
        reason: BackupFailureReason.unsupportedSchema,
      );
    }
    if (databaseVersion < 1 ||
        databaseVersion > AppDatabase.schemaVersionNumber) {
      throw const BackupFormatException(
        'Unsupported database schema version',
        reason: BackupFailureReason.unsupportedSchema,
      );
    }

    final entries = <String, ArchiveFile>{};
    for (final entry in archive.files) {
      if (entry.isDirectory) continue;
      final name = entry.name;
      if (name == 'manifest.json') continue;
      if (!_isSafeArchivePath(name) ||
          (name != 'database/daftari.sqlite' &&
              !_isSafeReceiptArchivePath(name)) ||
          entries.containsKey(name)) {
        throw const BackupFormatException('Unsafe or duplicate backup file');
      }
      entries[name] = entry;
    }
    final files = manifest['files'];
    if (files is! List ||
        files.any((file) => file is! String) ||
        files.toSet().length != files.length ||
        !setEquals(files.cast<String>().toSet(), entries.keys.toSet())) {
      throw const BackupFormatException(
        'Backup file list does not match the archive',
      );
    }

    final stagedDatabase = File(p.join(stage.path, 'daftari.sqlite'));
    await stagedDatabase.writeAsBytes(databaseBytes, flush: true);
    final stagedReceipts = Directory(p.join(stage.path, 'receipts'));
    await stagedReceipts.create(recursive: true);
    for (final entry in entries.values) {
      if (!entry.name.startsWith('receipts/')) continue;
      final name = entry.name.substring('receipts/'.length);
      await File(
        p.join(stagedReceipts.path, name),
      ).writeAsBytes(entry.content, flush: true);
    }
    await _validateDatabase(
      AppDatabase(NativeDatabase(stagedDatabase)),
      receiptsDirectory: stagedReceipts,
      closeAfterValidation: true,
    );
  }

  Future<void> _validateDatabase(
    AppDatabase database, {
    required Directory receiptsDirectory,
    required bool closeAfterValidation,
  }) async {
    try {
      final integrity = await database
          .customSelect('PRAGMA integrity_check')
          .getSingle();
      if (integrity.read<String>('integrity_check') != 'ok') {
        throw const BackupFormatException(
          'Database integrity check failed',
          reason: BackupFailureReason.integrityFailure,
        );
      }
      final version = await database
          .customSelect('PRAGMA user_version')
          .getSingle();
      if (version.read<int>('user_version') !=
          AppDatabase.schemaVersionNumber) {
        throw const BackupFormatException(
          'Database schema migration failed',
          reason: BackupFailureReason.unsupportedSchema,
        );
      }
      final payments = await database.select(database.payments).get();
      for (final payment in payments) {
        final receiptPath = payment.receiptPath;
        if (receiptPath != null && !_isSafeReceiptFileName(receiptPath)) {
          throw const BackupFormatException(
            'Backup contains an unsafe receipt path',
            reason: BackupFailureReason.integrityFailure,
          );
        }
      }
      await database.select(database.merchants).get();
      final itemTotals = await database
          .customSelect('''
            SELECT debts.id, debts.amount, SUM(debt_items.line_total) AS item_total
            FROM debts
            JOIN debt_items ON debt_items.debt_id = debts.id
            GROUP BY debts.id
            HAVING debts.amount != SUM(debt_items.line_total)
          ''')
          .get();
      if (itemTotals.isNotEmpty) {
        throw const BackupFormatException(
          'Debt amount does not match its product total',
          reason: BackupFailureReason.integrityFailure,
        );
      }
      await database.select(database.debts).get();
      await database.select(database.debtItems).get();
    } on BackupFormatException {
      rethrow;
    } catch (error) {
      throw BackupFormatException(
        'Database validation failed: $error',
        reason: BackupFailureReason.integrityFailure,
      );
    } finally {
      if (closeAfterValidation) await database.close();
    }
  }

  Future<void> _closeCurrentDatabase() async {
    final database = _databaseOverride ?? getIt<AppDatabase>();
    await database.close();
  }

  Future<AppDatabase> _openCurrentDatabase(File currentDatabase) async {
    if (_databaseOverride != null) {
      return AppDatabase(NativeDatabase(currentDatabase));
    }
    await _resetDatabaseLocator();
    return getIt<AppDatabase>();
  }

  Future<void> _resetDatabaseLocator() async {
    await getIt.reset();
    setupServiceLocator();
  }

  Future<void> _createProtectionCopy({
    required File currentDatabase,
    required Directory receiptsDirectory,
    required Directory protection,
  }) async {
    await protection.create(recursive: true);
    if (await currentDatabase.exists()) {
      await currentDatabase.copy(p.join(protection.path, 'daftari.sqlite'));
    }
    if (await receiptsDirectory.exists()) {
      if (!await receiptsDirectory.stat().then(
        (stat) => stat.type == FileSystemEntityType.directory,
      )) {
        throw const BackupFormatException(
          'Receipt storage is not a directory',
          reason: BackupFailureReason.restoreFailure,
        );
      }
      final protectedReceipts = Directory(p.join(protection.path, 'receipts'));
      await protectedReceipts.create(recursive: true);
      await for (final entity in receiptsDirectory.list(followLinks: false)) {
        if (entity is File) {
          await entity.copy(
            p.join(protectedReceipts.path, p.basename(entity.path)),
          );
        }
      }
    }
  }

  Future<void> _writeJournal(
    Directory documents, {
    required String id,
    required String state,
    required bool databaseExisted,
    required bool receiptsExisted,
  }) async {
    final journal = File(p.join(documents.path, _journalFileName));
    final temporary = File('${journal.path}.tmp');
    await temporary.writeAsString(
      jsonEncode({
        'version': 1,
        'id': id,
        'state': state,
        'databaseExisted': databaseExisted,
        'receiptsExisted': receiptsExisted,
      }),
      flush: true,
    );
    if (await journal.exists()) await journal.delete();
    await temporary.rename(journal.path);
  }

  Future<void> _writeCommitMarker(Directory documents, String id) async {
    final marker = File(p.join(documents.path, _commitMarkerFileName));
    await marker.writeAsString(
      jsonEncode({'version': 1, 'id': id}),
      flush: true,
    );
  }

  Future<void> _installStagedFiles(
    Directory documents,
    Directory stage,
    String id,
  ) async {
    final currentDatabase = File(p.join(documents.path, 'daftari.sqlite'));
    final stagedDatabase = File(p.join(stage.path, 'daftari.sqlite'));
    final displacedDatabase = File(
      p.join(documents.path, '.daftari-restore-replaced-$id.sqlite'),
    );
    await _replaceFile(
      source: stagedDatabase,
      destination: currentDatabase,
      displaced: displacedDatabase,
    );

    final currentReceipts = Directory(p.join(documents.path, 'receipts'));
    final stagedReceipts = Directory(p.join(stage.path, 'receipts'));
    final displacedReceipts = Directory(
      p.join(documents.path, '.receipts-restore-replaced-$id'),
    );
    await _replaceDirectory(
      source: stagedReceipts,
      destination: currentReceipts,
      displaced: displacedReceipts,
    );
  }

  Future<void> _replaceFile({
    required File source,
    required File destination,
    required File displaced,
  }) async {
    if (await destination.exists()) await destination.rename(displaced.path);
    try {
      await source.rename(destination.path);
    } catch (_) {
      if (await displaced.exists() && !await destination.exists()) {
        await displaced.rename(destination.path);
      }
      rethrow;
    }
  }

  Future<void> _replaceDirectory({
    required Directory source,
    required Directory destination,
    required Directory displaced,
  }) async {
    if (await destination.exists()) await destination.rename(displaced.path);
    try {
      await source.rename(destination.path);
    } catch (_) {
      if (await displaced.exists() && !await destination.exists()) {
        await displaced.rename(destination.path);
      }
      rethrow;
    }
  }

  Future<void> _restoreProtectionCopy(
    Directory documents, {
    required String id,
    required bool databaseExisted,
    required bool receiptsExisted,
  }) async {
    final protection = Directory(
      p.join(documents.path, '.restore-protection-$id'),
    );
    final currentDatabase = File(p.join(documents.path, 'daftari.sqlite'));
    final protectedDatabase = File(p.join(protection.path, 'daftari.sqlite'));
    if (databaseExisted) {
      if (await protectedDatabase.exists()) {
        await _replaceFile(
          source: protectedDatabase,
          destination: currentDatabase,
          displaced: File(
            p.join(documents.path, '.daftari-restore-discard-$id.sqlite'),
          ),
        );
      } else if (!await currentDatabase.exists()) {
        throw const BackupFormatException(
          'Protected database is missing',
          reason: BackupFailureReason.recoveryRequired,
        );
      }
    } else {
      await _deleteFileIfExists(currentDatabase);
    }

    final currentReceipts = Directory(p.join(documents.path, 'receipts'));
    final protectedReceipts = Directory(p.join(protection.path, 'receipts'));
    if (receiptsExisted) {
      if (await protectedReceipts.exists()) {
        await _replaceDirectory(
          source: protectedReceipts,
          destination: currentReceipts,
          displaced: Directory(
            p.join(documents.path, '.receipts-restore-discard-$id'),
          ),
        );
      } else if (!await currentReceipts.exists()) {
        throw const BackupFormatException(
          'Protected receipt files are missing',
          reason: BackupFailureReason.recoveryRequired,
        );
      }
    } else {
      await _deleteDirectoryIfExists(currentReceipts);
    }
  }

  Future<void> _cleanupRestoreArtifacts(Directory documents, String id) async {
    await _deleteDirectoryIfExists(
      Directory(p.join(documents.path, '.restore-stage-$id')),
    );
    await _deleteDirectoryIfExists(
      Directory(p.join(documents.path, '.restore-protection-$id')),
    );
    await _deleteDirectoryIfExists(
      Directory(p.join(documents.path, '.receipts-restore-replaced-$id')),
    );
    await _deleteDirectoryIfExists(
      Directory(p.join(documents.path, '.receipts-restore-discard-$id')),
    );
    await _deleteFileIfExists(
      File(p.join(documents.path, '.daftari-restore-replaced-$id.sqlite')),
    );
    await _deleteFileIfExists(
      File(p.join(documents.path, '.daftari-restore-discard-$id.sqlite')),
    );
  }

  Future<void> _deleteFileIfExists(File file) async {
    if (await file.exists()) await file.delete();
  }

  Future<void> _deleteDirectoryIfExists(Directory directory) async {
    if (await directory.exists()) await directory.delete(recursive: true);
  }

  bool _hasSqliteHeader(Uint8List bytes) {
    return bytes.length >= 100 &&
        utf8.decode(bytes.sublist(0, 16), allowMalformed: true) ==
            'SQLite format 3\u0000';
  }

  bool _isSafeArchivePath(String name) {
    return name.isNotEmpty &&
        !name.contains('\\') &&
        !p.isAbsolute(name) &&
        !name
            .split('/')
            .any((part) => part.isEmpty || part == '.' || part == '..');
  }

  bool _isSafeReceiptArchivePath(String name) {
    if (!name.startsWith('receipts/')) return false;
    return _isSafeReceiptFileName(name.substring('receipts/'.length));
  }

  bool _isSafeReceiptFileName(String fileName) {
    return fileName.isNotEmpty &&
        fileName != '.' &&
        fileName != '..' &&
        !fileName.contains('/') &&
        !fileName.contains('\\') &&
        !p.isAbsolute(fileName) &&
        p.basename(fileName) == fileName;
  }

  bool setEquals<T>(Set<T> left, Set<T> right) {
    return left.length == right.length && left.containsAll(right);
  }
}
