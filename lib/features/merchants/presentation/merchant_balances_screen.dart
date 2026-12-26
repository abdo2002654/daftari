import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../core/database/app_database.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/empty_state.dart';
import '../../debts/data/debt_repository.dart';
import '../../payments/data/payment_repository.dart';
import '../data/merchant_repository.dart';
import 'package:daftari/core/domain/ledger_type.dart';

enum MerchantBalanceType { due, credit }

class MerchantBalancesScreen extends StatefulWidget {
  const MerchantBalancesScreen({super.key, required this.type});

  final MerchantBalanceType type;

  @override
  State<MerchantBalancesScreen> createState() => _MerchantBalancesScreenState();
}

class _MerchantBalancesScreenState extends State<MerchantBalancesScreen> {
  late Future<List<_MerchantBalance>> _merchants;

  @override
  void initState() {
    super.initState();
    _merchants = _loadMerchants();
  }

  Future<List<_MerchantBalance>> _loadMerchants() async {
    final results = await Future.wait([
      getIt<MerchantRepository>().getAll(ledgerType: LedgerType.payable),
      getIt<DebtRepository>().getAll(ledgerType: LedgerType.payable),
      getIt<PaymentRepository>().getAll(ledgerType: LedgerType.payable),
    ]);
    final merchants = results[0] as List<Merchant>;
    final debts = results[1] as List<Debt>;
    final payments = results[2] as List<Payment>;
    final balances = <int, int>{};

    for (final debt in debts) {
      balances.update(
        debt.merchantId,
        (balance) => balance + debt.amount,
        ifAbsent: () => debt.amount,
      );
    }
    for (final payment in payments) {
      balances.update(
        payment.merchantId,
        (balance) => balance - payment.amount,
        ifAbsent: () => -payment.amount,
      );
    }

    return [
      for (final merchant in merchants)
        if (_isIncluded(balances[merchant.id] ?? 0))
          _MerchantBalance(merchant: merchant, balance: balances[merchant.id]!),
    ];
  }

  bool _isIncluded(int balance) {
    return widget.type == MerchantBalanceType.due ? balance > 0 : balance < 0;
  }

  void _retry() {
    setState(() {
      _merchants = _loadMerchants();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDue = widget.type == MerchantBalanceType.due;
    return Scaffold(
      appBar: AppBar(
        title: Text(isDue ? l10n.debts : l10n.owedToYou),
        actions: [
          if (!isDue)
            IconButton(
              tooltip: l10n.payments,
              icon: const Icon(Icons.receipt_long_outlined),
              onPressed: () => context.push('/payments/history'),
            ),
        ],
      ),
      body: FutureBuilder<List<_MerchantBalance>>(
        future: _merchants,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _LoadError(message: l10n.recordsLoadFailed, onRetry: _retry);
          }
          final merchants = snapshot.data!;
          if (merchants.isEmpty) {
            return EmptyState(
              icon: isDue ? Icons.receipt_long_outlined : Icons.account_balance,
              illustrationAsset: isDue
                  ? 'assets/illustrations/empty_debts.svg'
                  : 'assets/illustrations/empty_balance.svg',
              title: isDue ? l10n.noOutstandingDebts : l10n.noOwedMerchants,
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: merchants.length,
            itemBuilder: (context, index) {
              final item = merchants[index];
              return Card(
                child: ListTile(
                  title: Text(
                    item.merchant.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(isDue ? l10n.due : l10n.credit),
                  trailing: Text(
                    Money.format(item.balance.abs()),
                    style: TextStyle(
                      color: isDue
                          ? Theme.of(context).colorScheme.error
                          : Colors.green,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () => context.push('/merchants/${item.merchant.id}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _MerchantBalance {
  const _MerchantBalance({required this.merchant, required this.balance});

  final Merchant merchant;
  final int balance;
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(l10n.retry),
          ),
        ],
      ),
    );
  }
}
