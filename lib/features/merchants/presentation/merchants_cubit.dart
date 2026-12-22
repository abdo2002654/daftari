import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/database/app_database.dart';
import '../../debts/data/debt_repository.dart';
import '../data/merchant_repository.dart';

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
  MerchantsCubit(this.repository, this.debtRepository) : super(null);

  final MerchantRepository repository;
  final DebtRepository debtRepository;

  Future<void> load([String query = '']) async {
    final merchants = await repository.search(query);
    final debts = await debtRepository.getAll();
    final balances = <int, int>{};
    for (final merchant in merchants) {
      balances[merchant.id] = await repository.balanceFor(merchant.id);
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
