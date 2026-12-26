import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/domain/ledger_type.dart';
import '../../../core/utils/app_motion.dart';
import '../../../core/widgets/animated_money_text.dart';
import '../../../core/widgets/empty_state.dart';
import '../data/stats_repository.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late final Future<_StatsData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_StatsData> _load() async {
    final repository = getIt<StatsRepository>();
    final now = DateTime.now();
    final receivable = await repository.netFor(LedgerType.receivable);
    final payable = await repository.netFor(LedgerType.payable);
    final current = await repository.monthValues(now);
    final previous = await repository.monthValues(
      DateTime(now.year, now.month - 1, 1),
    );
    final months = await repository.sixMonthPoints(now);
    final customers = await repository.topMerchants(LedgerType.receivable);
    final merchants = await repository.topMerchants(LedgerType.payable);
    final overdue = await repository.overdueCustomers(now);
    return _StatsData(
      receivable: receivable,
      payable: payable,
      current: current,
      previous: previous,
      months: months,
      customers: customers,
      merchants: merchants,
      overdue: overdue,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.stats)),
      body: FutureBuilder<_StatsData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return EmptyState(
              icon: Icons.analytics_outlined,
              title: l10n.stats,
            );
          }
          final data = snapshot.data!;
          final receivable = data.receivable > 0 ? data.receivable : 0;
          final payable = data.payable > 0 ? data.payable : 0;
          final net = receivable - payable;
          return AppMotion.fadeIn(
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'المستحق لك',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                AnimatedMoneyText(amount: receivable),
                const SizedBox(height: 12),
                Text(
                  'المستحق عليك',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                AnimatedMoneyText(amount: payable),
                const SizedBox(height: 12),
                Text('الصافي', style: Theme.of(context).textTheme.titleMedium),
                AnimatedMoneyText(amount: net),
                const SizedBox(height: 8),
                const Text('الأرقام اسمية وغير معدلة للتضخم'),
                const Divider(),
                Text(
                  'هذا الشهر مقابل الشهر السابق',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  'مبيعات آجلة: ${data.current.creditSales} / ${data.previous.creditSales}',
                ),
                Text(
                  'تحصيلات: ${data.current.collections} / ${data.previous.collections}',
                ),
                Text(
                  'ديون أخذت: ${data.current.debtTaken} / ${data.previous.debtTaken}',
                ),
                Text(
                  'مدفوعات: ${data.current.paymentsMade} / ${data.previous.paymentsMade}',
                ),
                const Divider(),
                Text(
                  'آخر 6 أشهر',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final point in data.months)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 44,
                          child: Text('${point.month}/${point.year % 100}'),
                        ),
                        Expanded(
                          child: Container(
                            height: 12,
                            color: Colors.amber,
                            width: double.infinity,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Container(
                            height: 12,
                            color: Colors.green,
                            width: double.infinity,
                          ),
                        ),
                      ],
                    ),
                  ),
                const Divider(),
                Text(
                  'أكثر العملاء مديونية',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final customer in data.customers)
                  ListTile(
                    title: Text(customer.name),
                    trailing: Text(customer.balance.toString()),
                    onTap: () => context.push('/merchants/${customer.id}'),
                  ),
                Text(
                  'أكثر التجار مديونية',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final merchant in data.merchants)
                  ListTile(
                    title: Text(merchant.name),
                    trailing: Text(merchant.balance.toString()),
                    onTap: () => context.push('/merchants/${merchant.id}'),
                  ),
                const Divider(),
                Text(
                  'العملاء المتأخرون (${data.overdue.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final customer in data.overdue)
                  ListTile(
                    title: Text(customer.name),
                    trailing: Text(customer.balance.toString()),
                    onTap: () => context.push('/merchants/${customer.id}'),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatsData {
  const _StatsData({
    required this.receivable,
    required this.payable,
    required this.current,
    required this.previous,
    required this.months,
    required this.customers,
    required this.merchants,
    required this.overdue,
  });

  final int receivable;
  final int payable;
  final StatsMonthValues current;
  final StatsMonthValues previous;
  final List<StatsMonthPoint> months;
  final List<StatsTopMerchant> customers;
  final List<StatsTopMerchant> merchants;
  final List<StatsOverdueCustomer> overdue;
}
