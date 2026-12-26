import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/app_database.dart';
import '../../backup/data/backup_service.dart';
import '../../debts/data/debt_repository.dart';
import '../../merchants/data/merchant_repository.dart';
import '../../payments/data/payment_repository.dart';
import '../../ledger/data/active_record_query.dart';
import '../domain/recent_operation.dart';
import 'package:daftari/core/domain/ledger_type.dart';

class DashboardState {
  const DashboardState({
    required this.totalDebts,
    required this.totalPayments,
    required this.merchantCount,
    required this.mostIndebtedMerchants,
    required this.recentOperations,
    required this.incompleteDebts,
    required this.merchantNames,
    this.error,
  }) : isLoading = false;

  const DashboardState.loading()
    : totalDebts = 0,
      totalPayments = 0,
      merchantCount = 0,
      mostIndebtedMerchants = const [],
      recentOperations = const [],
      incompleteDebts = const [],
      merchantNames = const {},
      error = null,
      isLoading = true;

  const DashboardState.failure(this.error)
    : totalDebts = 0,
      totalPayments = 0,
      merchantCount = 0,
      mostIndebtedMerchants = const [],
      recentOperations = const [],
      incompleteDebts = const [],
      merchantNames = const {},
      isLoading = false;

  final int totalDebts;
  final int totalPayments;
  final int merchantCount;
  final List<MerchantBalance> mostIndebtedMerchants;
  final List<RecentOperation> recentOperations;
  final List<Debt> incompleteDebts;
  final Map<int, String> merchantNames;
  final Object? error;
  final bool isLoading;

  DashboardState copyWith({bool? isBackupReminderDismissed}) {
    return DashboardState(
      totalDebts: totalDebts,
      totalPayments: totalPayments,
      merchantCount: merchantCount,
      mostIndebtedMerchants: mostIndebtedMerchants,
      recentOperations: recentOperations,
      incompleteDebts: incompleteDebts,
      merchantNames: merchantNames,
      error: error,
    );
  }
}

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit({
    required this.debtRepository,
    required this.paymentRepository,
    required this.merchantRepository,
    required this.backupService,
    required this.ledgerType,
  }) : super(const DashboardState.loading());

  final DebtRepository debtRepository;
  final PaymentRepository paymentRepository;
  final MerchantRepository merchantRepository;
  final BackupService backupService;
  final LedgerType ledgerType;

  Future<void> load() async {
    if (state.isLoading || state.error != null) {
      emit(const DashboardState.loading());
    }
    try {
      final merchants = await merchantRepository
          .getAll(ledgerType: ledgerType)
          .timeout(const Duration(seconds: 15));
      final debts = await debtRepository
          .getAll(ledgerType: ledgerType)
          .timeout(const Duration(seconds: 15));
      final payments = await paymentRepository
          .getAll(ledgerType: ledgerType)
          .timeout(const Duration(seconds: 15));
      final balances = merchantRepository.calculateBalances(
        merchants: merchants,
        debts: debts,
        payments: payments,
        ledgerType: ledgerType,
      );

      var totalDebts = 0;
      var totalPayments = 0;
      for (final item in balances) {
        if (item.balance > 0) {
          totalDebts += item.balance;
        } else if (item.balance < 0) {
          totalPayments -= item.balance;
        }
      }
      final merchantNames = {
        for (final merchant in merchants) merchant.id: merchant.name,
      };

      final recent =
          <RecentOperation>[
            for (final debt in debts)
              RecentOperation(
                id: debt.id,
                merchantName: merchantNames[debt.merchantId] ?? '',
                amount: debt.amount,
                isDebt: true,
                description: debt.description,
                createdAt: debt.createdAt,
                transactionDate: debt.transactionDate,
              ),
            for (final payment in payments)
              RecentOperation(
                id: payment.id,
                merchantName: merchantNames[payment.merchantId] ?? '',
                amount: payment.amount,
                isDebt: false,
                description: payment.description,
                createdAt: payment.createdAt,
                transactionDate: payment.transactionDate,
              ),
          ]..sort((left, right) {
            final dateComparison = right.transactionDate.compareTo(
              left.transactionDate,
            );
            if (dateComparison != 0) return dateComparison;
            final createdComparison = right.createdAt.compareTo(left.createdAt);
            if (createdComparison != 0) return createdComparison;
            final idComparison = right.id.compareTo(left.id);
            if (idComparison != 0) return idComparison;
            if (left.isDebt == right.isDebt) return 0;
            return left.isDebt ? -1 : 1;
          });

      emit(
        DashboardState(
          totalDebts: totalDebts,
          totalPayments: totalPayments,
          merchantCount: ActiveRecordQuery.merchantCount(
            debts: debts,
            payments: payments,
          ),
          mostIndebtedMerchants: merchantRepository.mostIndebted(
            balances,
            ledgerType: ledgerType,
          ),
          recentOperations: recent.take(10).toList(growable: false),
          incompleteDebts: debts
              .where((debt) => debt.amount == 0)
              .toList(growable: false),
          merchantNames: merchantNames,
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('Dashboard load failed: $error\n$stackTrace');
      addError(error, stackTrace);
      emit(DashboardState.failure(error));
    }
  }
}
