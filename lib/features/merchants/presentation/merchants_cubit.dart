import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/app_database.dart';
import '../../debts/data/debt_repository.dart';
import '../data/merchant_repository.dart';
import 'package:daftari/core/domain/ledger_type.dart';

class MerchantListState {
  const MerchantListState({
    required this.merchants,
    required this.balances,
    required this.merchantsWithIncompleteDebts,
  });

  final List<Merchant> merchants;
  final Map<int, int> balances;
  final Set<int> merchantsWithIncompleteDebts;
}

class MerchantsCubit extends Cubit<MerchantListState?> {
  MerchantsCubit(this.repository, this.debtRepository, this.ledgerType)
    : super(null);

  final MerchantRepository repository;
  final DebtRepository debtRepository;
  final LedgerType ledgerType;

  Future<void> load([String query = '']) async {
    final merchants = await repository.search(query, ledgerType: ledgerType);
    final debts = await debtRepository.getAll(ledgerType: ledgerType);
    final balances = <int, int>{};
    for (final merchant in merchants) {
      balances[merchant.id] = await repository.balanceFor(
        merchant.id,
        ledgerType: ledgerType,
      );
    }
    emit(
      MerchantListState(
        merchants: merchants,
        balances: balances,
        merchantsWithIncompleteDebts: {
          for (final debt in debts)
            if (debt.amount == 0) debt.merchantId,
        },
      ),
    );
  }
}
