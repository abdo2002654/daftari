import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

import '../../features/archive/data/archive_repository.dart';
import '../../features/archive/data/archive_service.dart';
import '../../features/backup/data/backup_service.dart';
import '../../features/debts/data/debt_repository.dart';
import '../../features/merchants/data/merchant_repository.dart';
import '../../features/payments/data/payment_repository.dart';
import '../../features/stats/data/stats_repository.dart';
import '../storage/receipt_service.dart';
import '../database/app_database.dart';

final getIt = GetIt.instance;
final databaseGeneration = ValueNotifier<int>(0);

void setupServiceLocator() {
  getIt.registerLazySingleton<AppDatabase>(AppDatabase.new);
  getIt.registerLazySingleton(() => MerchantRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => DebtRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => PaymentRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => ArchiveRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => StatsRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(
    () => ArchiveService(
      repository: getIt<ArchiveRepository>(),
      backupService: BackupService(),
      paymentRepository: getIt<PaymentRepository>(),
      receiptService: ReceiptService(),
    ),
  );
}
