import 'package:flutter/foundation.dart';

import '../../../core/storage/receipt_service.dart';
import '../../backup/data/backup_service.dart';
import '../../payments/data/payment_repository.dart';
import 'archive_repository.dart';

class ArchiveBackupException implements Exception {
  const ArchiveBackupException(this.cause);

  final Object cause;
}

class ArchiveService {
  ArchiveService({
    required this.repository,
    required this.backupService,
    required this.paymentRepository,
    required this.receiptService,
  });

  final ArchiveRepository repository;
  final BackupService backupService;
  final PaymentRepository paymentRepository;
  final ReceiptService receiptService;

  Future<void> permanentlyDeleteBatch(int batchId) async {
    try {
      await backupService.createLocalBackup();
    } catch (error, stackTrace) {
      debugPrint('Archive safety backup failed: $error\n$stackTrace');
      throw ArchiveBackupException(error);
    }

    final receiptPaths = await repository.deleteBatchPermanently(batchId);
    for (final receiptPath in receiptPaths) {
      try {
        await receiptService.deleteIfUnused(
          receiptPath: receiptPath,
          isStillUsed: paymentRepository.isReceiptUsed,
        );
      } catch (error, stackTrace) {
        debugPrint(
          'Archived receipt cleanup failed for $receiptPath: '
          '$error\n$stackTrace',
        );
      }
    }
  }
}
