import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/ledger_calculator.dart';
import '../../debts/data/debt_repository.dart';
import '../../payments/data/payment_repository.dart';
import '../data/merchant_repository.dart';
import 'package:daftari/core/domain/ledger_type.dart';

class MerchantDetailState {
  const MerchantDetailState({
    required this.merchant,
    required this.debts,
    required this.payments,
    required this.timeline,
    required this.totalDebts,
    required this.totalPayments,
    required this.balance,
  });

  final Merchant merchant;
  final List<Debt> debts;
  final List<Payment> payments;
  final List<MerchantTimelineItem> timeline;
  final int totalDebts;
  final int totalPayments;
  final int balance;
}

class MerchantTimelineItem {
  const MerchantTimelineItem({
    required this.entry,
    required this.runningBalance,
    this.isSettlementPayment = false,
    this.description,
    this.receiptPath,
  });

  final LedgerEntry entry;
  final int runningBalance;
  final bool isSettlementPayment;
  final String? description;
  final String? receiptPath;
}

class MerchantDetailCubit extends Cubit<MerchantDetailState?> {
  MerchantDetailCubit({
    required this.merchantId,
    required this.merchantRepository,
    required this.debtRepository,
    required this.paymentRepository,
    required this.ledgerType,
  }) : super(null);

  final int merchantId;
  final MerchantRepository merchantRepository;
  final DebtRepository debtRepository;
  final PaymentRepository paymentRepository;
  final LedgerType ledgerType;

  Future<void> load() async {
    final merchants = await merchantRepository.getAll(ledgerType: ledgerType);
    Merchant? merchant;
    for (final item in merchants) {
      if (item.id == merchantId) {
        merchant = item;
        break;
      }
    }
    if (merchant == null) return;

    final debts = await debtRepository.forMerchant(
      merchantId,
      ledgerType: ledgerType,
    );
    final payments = await paymentRepository.forMerchant(
      merchantId,
      ledgerType: ledgerType,
    );
    final entries = <LedgerEntry>[
      for (final debt in debts)
        LedgerEntry(
          id: debt.id,
          createdAt: debt.createdAt,
          transactionDate: debt.transactionDate,
          amount: debt.amount,
          isDebt: true,
        ),
      for (final payment in payments)
        LedgerEntry(
          id: payment.id,
          createdAt: payment.createdAt,
          transactionDate: payment.transactionDate,
          amount: payment.amount,
          isDebt: false,
        ),
    ];
    final totalDebts = debts.fold<int>(0, (sum, debt) => sum + debt.amount);
    final totalPayments = payments.fold<int>(
      0,
      (sum, payment) => sum + payment.amount,
    );
    final settlingPaymentIds = LedgerCalculator.settlingPaymentIds(entries);
    final debtsById = {for (final debt in debts) debt.id: debt};
    final paymentsById = {for (final payment in payments) payment.id: payment};
    final timeline = [
      for (final position in LedgerCalculator.timeline(entries))
        MerchantTimelineItem(
          entry: position.entry,
          runningBalance: position.runningBalance,
          isSettlementPayment:
              !position.entry.isDebt &&
              settlingPaymentIds.contains(position.entry.id),
          description: position.entry.isDebt
              ? debtsById[position.entry.id]?.description
              : paymentsById[position.entry.id]?.description,
          receiptPath: position.entry.isDebt
              ? null
              : paymentsById[position.entry.id]?.receiptPath,
        ),
    ];

    emit(
      MerchantDetailState(
        merchant: merchant,
        debts: debts,
        payments: payments,
        timeline: timeline,
        totalDebts: totalDebts,
        totalPayments: totalPayments,
        balance: totalDebts - totalPayments,
      ),
    );
  }
}
