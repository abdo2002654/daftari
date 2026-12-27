import 'package:daftari/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/presentation/ledger_presentation.dart';
import '../../../core/domain/ledger_type.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/pending_amount_indicator.dart';
import '../../debts/data/debt_repository.dart';
import '../data/merchant_repository.dart';
import 'merchants_cubit.dart';

class MerchantsScreen extends StatelessWidget {
  const MerchantsScreen({super.key, this.ledgerType = LedgerType.payable});

  final LedgerType ledgerType;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      key: ValueKey(ledgerType),
      create: (_) => MerchantsCubit(
        getIt<MerchantRepository>(),
        getIt<DebtRepository>(),
        ledgerType,
      )..load(),
      child: _MerchantsView(ledgerType: ledgerType),
    );
  }
}

class _MerchantsView extends StatefulWidget {
  const _MerchantsView({required this.ledgerType});

  final LedgerType ledgerType;

  @override
  State<_MerchantsView> createState() => _MerchantsViewState();
}

class _MerchantsViewState extends State<_MerchantsView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final presentation = LedgerPresentation.of(context);
    final cubit = context.read<MerchantsCubit>();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          presentation.listTitle(l10n, widget.ledgerType),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: l10n.search,
                labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: cubit.load,
            ),
          ),
          SizedBox(height: 40),
          Expanded(
            child: BlocBuilder<MerchantsCubit, MerchantListState?>(
              builder: (context, state) {
                if (state == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.merchants.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 26),
                        SizedBox(
                          height: 150,
                          child: SvgPicture.asset(
                            'assets/illustrations/empty_merchants.svg',
                            fit: BoxFit.contain,
                            semanticsLabel: l10n.noMerchants,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(l10n.noMerchants, style: TextStyle(fontSize: 24)),
                        const SizedBox(height: 32),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                Theme.of(context).brightness == Brightness.dark
                                ? Color(0xFFFDE68A)
                                : Color(0xFFD97706),
                          ),
                          onPressed: () => _pushAndReload(
                            context,
                            '/debts/new?ledger=${widget.ledgerType.databaseName}',
                          ),
                          child: Text(
                            presentation.addDebtLabel(l10n, widget.ledgerType),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: state.merchants.length,
                  itemBuilder: (context, index) {
                    final merchant = state.merchants[index];
                    final balance = state.balances[merchant.id] ?? 0;
                    final status = balance > 0
                        ? l10n.due
                        : balance < 0
                        ? l10n.credit
                        : l10n.settled;
                    final color = balance > 0
                        ? Theme.of(context).colorScheme.error
                        : balance < 0
                        ? Colors.green
                        : Colors.teal;
                    final hasIncompleteDebt = state.merchantsWithIncompleteDebts
                        .contains(merchant.id);
                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: EdgeInsetsGeometry.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: ListTile(
                          title: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                merchant.name,
                                style: TextStyle(fontWeight: .w700),
                              ),
                              if (hasIncompleteDebt) ...[
                                const SizedBox(width: 8),
                                PendingAmountIndicator(
                                  semanticLabel: l10n.incompleteDebtNotice,
                                ),
                              ],
                            ],
                          ),
                          subtitle: Text(status),
                          trailing: Text(
                            Money.format(balance),
                            style: TextStyle(
                              color: color,
                              fontSize: 18,
                              fontWeight: .w700,
                            ),
                          ),
                          onTap: () async {
                            await context.push('/merchants/${merchant.id}');
                            if (context.mounted) {
                              await cubit.load(_searchController.text);
                            }
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pushAndReload(BuildContext context, String location) async {
    await context.push<void>(location);
    if (!context.mounted) return;
    await context.read<DashboardCubit>().load();
  }
}
