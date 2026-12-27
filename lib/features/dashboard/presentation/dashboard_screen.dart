import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/presentation/ledger_presentation.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/app_motion.dart';
import '../../../core/widgets/animated_money_text.dart';
import '../../../core/widgets/pending_amount_indicator.dart';
import '../../../core/widgets/press_scale.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../../../core/widgets/transaction_insertion_feedback.dart';
import '../../backup/data/backup_service.dart';
import '../../debts/data/debt_repository.dart';
import '../../merchants/data/merchant_repository.dart';
import '../../payments/data/payment_repository.dart';
import '../../transactions/domain/new_transaction_reference.dart';
import '../../../core/domain/ledger_type.dart';
import 'dashboard_cubit.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, this.ledgerType = LedgerType.payable});

  final LedgerType ledgerType;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: databaseGeneration,
      builder: (context, generation, _) => BlocProvider(
        key: ValueKey(generation),
        create: (_) => DashboardCubit(
          debtRepository: getIt<DebtRepository>(),
          paymentRepository: getIt<PaymentRepository>(),
          merchantRepository: getIt<MerchantRepository>(),
          backupService: BackupService(),
          ledgerType: ledgerType,
        )..load(),
        child: _DashboardView(ledgerType: ledgerType),
      ),
    );
  }
}

class _DashboardView extends StatefulWidget {
  const _DashboardView({required this.ledgerType});

  final LedgerType ledgerType;

  @override
  State<_DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<_DashboardView> {
  bool _entrancePlayed = false;
  NewTransactionReference? _newTransaction;

  void _markEntrancePlayed() {
    _entrancePlayed = true;
  }

  void _clearNewTransaction(NewTransactionReference transaction) {
    if (_newTransaction != transaction) return;
    setState(() => _newTransaction = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final presentation = LedgerPresentation.of(context);
    return Scaffold(
      // appbar
      appBar: AppBar(
        titleSpacing: 20,
        title: Text(
          l10n.appTitle,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: l10n.stats,
            onPressed: () => context.push('/stats'),
            icon: const Icon(Icons.analytics_outlined),
          ),
          BlocBuilder<DashboardCubit, DashboardState>(
            builder: (context, state) => IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: Theme.of(context).brightness == Brightness.dark
                    ? Color(0x55020617)
                    : Color.fromARGB(25, 70, 126, 115),
                foregroundColor: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Color(0xFF020617),
              ),
              tooltip: l10n.amountNotifications,
              onPressed: () => _showAmountNotifications(context, state),
              icon: Badge(
                isLabelVisible: state.incompleteDebts.isNotEmpty,
                label: Text('${state.incompleteDebts.length}'),
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: Theme.of(context).brightness == Brightness.dark
                    ? Color(0x55020617)
                    : Color.fromARGB(25, 70, 126, 115),
                foregroundColor: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Color(0xFF020617),
              ),
              tooltip: l10n.settings,
              onPressed: () => context.push('/settings'),
              icon: const Icon(Icons.settings_outlined),
            ),
          ),
        ],
      ),

      // page body
      body: BlocBuilder<DashboardCubit, DashboardState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          // on error, show error message and retry button
          if (state.error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.dashboardLoadFailed),
                    if (kDebugMode && state.error != null) ...[
                      const SizedBox(height: 8),
                      SelectableText(
                        state.error.toString(),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => context.read<DashboardCubit>().load(),
                      icon: const Icon(Icons.refresh),
                      label: Text(l10n.retry),
                    ),
                  ],
                ),
              ),
            );
          }

          // calculate net balance and determine label and color
          final netBalance = state.totalDebts - state.totalPayments;
          final netBalanceLabel = netBalance > 0
              ? l10n.due
              : netBalance < 0
              ? l10n.credit
              : l10n.noOutstandingBalance;
          final netBalanceColor = netBalance > 0
              ? Theme.of(context).colorScheme.error
              : netBalance < 0
              ? Theme.of(context).brightness == Brightness.dark
                    ? Color(0xFF6EE7B7)
                    : Color(0xFF059669)
              : Theme.of(context).colorScheme.onSurfaceVariant;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              StaggeredEntrance(
                key: const ValueKey('dashboard-summary-entrance'),
                index: 0,
                play: !_entrancePlayed,
                onStarted: _markEntrancePlayed,

                // summary card
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          _SummaryCard(
                            title: netBalanceLabel,
                            value: netBalance.abs(),
                            color: netBalanceColor,
                            icon: Icons.attach_money_rounded,
                            emphasize: true,
                          ),
                          Row(
                            spacing: 18,
                            children: [
                              Expanded(
                                child: _SummaryCard(
                                  title: l10n.totalDebts,
                                  value: state.totalDebts,
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Color(0xFFFCA5A5)
                                      : Color(0xFFDC2626),
                                  icon: Icons.arrow_circle_down,
                                  onTap: () =>
                                      _pushAndReload(context, '/debts'),
                                ),
                              ),
                              Expanded(
                                child: _SummaryCard(
                                  title: l10n.totalPayments,
                                  value: state.totalPayments,
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Color(0xFF6EE7B7)
                                      : Color(0xFF059669),
                                  icon: Icons.arrow_circle_up,
                                  onTap: () =>
                                      _pushAndReload(context, '/payments'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // merchants card
              StaggeredEntrance(
                key: const ValueKey('dashboard-merchants-entrance'),
                index: 1,
                play: !_entrancePlayed,
                onStarted: _markEntrancePlayed,
                child: Stack(
                  children: [
                    Card(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Color(0xFF334155)
                          : Color(0xFF1E1B4B),
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListTile(
                        title: Text(
                          '${l10n.merchants} · ${state.merchantCount}',
                          style: TextStyle(
                            fontWeight: .w700,
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? Color(0xFFF1F5F9)
                                : Colors.white,
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Color(0xFFF1F5F9)
                              : Colors.white,
                        ),
                        onTap: () => _pushAndReload(
                          context,
                          '/merchants?ledger=${widget.ledgerType.databaseName}',
                        ),
                      ),
                    ),
                    if (state.incompleteDebts.isNotEmpty)
                      PositionedDirectional(
                        top: 8,
                        end: 8,
                        child: PendingAmountIndicator(
                          semanticLabel: l10n.incompleteDebtNotice,
                        ),
                      ),
                  ],
                ),
              ),

              // action buttons
              const SizedBox(height: 12),
              StaggeredEntrance(
                key: const ValueKey('dashboard-actions-entrance'),
                index: 2,
                play: !_entrancePlayed,
                onStarted: _markEntrancePlayed,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: PressScale(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              backgroundColor:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Color(0xFFF87171)
                                  : Color(0xFFB91C1C),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () => _pushAndReload(
                              context,
                              '/debts/new?ledger=${widget.ledgerType.databaseName}',
                            ),
                            child: Text(
                              presentation.addDebtLabel(
                                l10n,
                                widget.ledgerType,
                              ),
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: PressScale(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              backgroundColor:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Color(0xFF34D399)
                                  : Color(0xFF047857),
                              foregroundColor:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.black
                                  : Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () => _pushAndReload(
                              context,
                              '/payments/new?ledger=${widget.ledgerType.databaseName}',
                            ),
                            child: Text(
                              presentation.addPaymentLabel(
                                l10n,
                                widget.ledgerType,
                              ),
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // most indebted merchants
              if (state.mostIndebtedMerchants.isNotEmpty) ...[
                StaggeredEntrance(
                  key: const ValueKey('dashboard-top-merchants-entrance'),
                  index: 3,
                  play: !_entrancePlayed,
                  onStarted: _markEntrancePlayed,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      Text(
                        l10n.mostIndebted,
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(fontWeight: .w700),
                      ),
                      const SizedBox(height: 10),
                      ...state.mostIndebtedMerchants.map(
                        (item) => Card(
                          child: ListTile(
                            title: Text(
                              item.merchant.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(l10n.due),
                            trailing: Text(
                              Money.format(item.balance),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onTap: () => _pushAndReload(
                              context,
                              '/merchants/${item.merchant.id}',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // recent operations
              const SizedBox(height: 36),
              StaggeredEntrance(
                key: const ValueKey('dashboard-recent-heading-entrance'),
                index: 4,
                play: !_entrancePlayed,
                onStarted: _markEntrancePlayed,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    l10n.recentOperations,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: .w900,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (state.recentOperations.isEmpty)
                StaggeredEntrance(
                  index: 5,
                  play: !_entrancePlayed,
                  onStarted: _markEntrancePlayed,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: [
                        const SizedBox(height: 26),
                        SizedBox(
                          height: 150,
                          child: SvgPicture.asset(
                            'assets/illustrations/empty_transactions.svg',
                            fit: BoxFit.contain,
                            semanticsLabel: l10n.noOperations,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(l10n.noOperations, style: TextStyle(fontSize: 24)),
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
                  ),
                )
              else
                ...state.recentOperations.asMap().entries.map((operationEntry) {
                  final operationIndex = operationEntry.key;
                  final operation = operationEntry.value;
                  final date = DateTime.tryParse(operation.transactionDate);
                  final dateText = date == null
                      ? operation.transactionDate
                      : DateFormat.yMMMd(
                          Localizations.localeOf(context).languageCode,
                        ).format(date);
                  final subtitle = [
                    dateText,
                    if (operation.description != null &&
                        operation.description!.isNotEmpty)
                      operation.description!,
                  ].join('\n');
                  final operationReference = _newTransaction;
                  final isNewTransaction =
                      operationReference?.id == operation.id &&
                      operationReference?.isDebt == operation.isDebt;
                  Widget row = Card(
                    key: ValueKey(
                      'dashboard-operation-${operation.isDebt}-${operation.id}',
                    ),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide.none,
                    ),
                    child: ListTile(
                      leading: Icon(
                        operation.isDebt
                            ? Icons.arrow_circle_down_sharp
                            : Icons.arrow_circle_up_sharp,
                        color: operation.isDebt
                            ? Theme.of(context).colorScheme.error
                            : Theme.of(context).brightness == Brightness.dark
                            ? Color(0xFF6EE7B7)
                            : Color(0xFF059669),
                      ),
                      title: Text(
                        operation.merchantName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (operation.isDebt && operation.amount == 0) ...[
                            PendingAmountIndicator(
                              semanticLabel: l10n.incompleteDebtNotice,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            operation.isDebt && operation.amount == 0
                                ? l10n.amountUnknown
                                : Money.format(operation.amount),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                              color: operation.isDebt
                                  ? Theme.of(context).colorScheme.error
                                  : Theme.of(context).brightness ==
                                        Brightness.dark
                                  ? Color(0xFF6EE7B7)
                                  : Color(0xFF059669),
                            ),
                          ),
                        ],
                      ),
                      onTap: () => _pushAndReload(
                        context,
                        '/transactions/${operation.isDebt ? 'debt' : 'payment'}/${operation.id}',
                      ),
                    ),
                  );
                  if (isNewTransaction) {
                    row = TransactionInsertionFeedback(
                      delayIndex: operationIndex < 6 ? 5 + operationIndex : 0,
                      highlightColor: Theme.of(context).colorScheme.primary,
                      onFinished: () =>
                          _clearNewTransaction(operationReference!),
                      child: row,
                    );
                  }
                  if (operationIndex < 6) {
                    row = StaggeredEntrance(
                      key: ValueKey(
                        'dashboard-operation-entrance-${operation.isDebt}-${operation.id}',
                      ),
                      index: 5 + operationIndex,
                      play: !_entrancePlayed,
                      onStarted: _markEntrancePlayed,
                      child: row,
                    );
                  }
                  return row;
                }),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showAmountNotifications(
    BuildContext context,
    DashboardState state,
  ) async {
    final cubit = context.read<DashboardCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      builder: (sheetContext) {
        var incompleteDebts = state.incompleteDebts;
        return StatefulBuilder(
          builder: (context, setModalState) {
            final l10n = AppLocalizations.of(context)!;
            return SafeArea(
              child: SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.7,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Text(
                            l10n.amountNotifications,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(l10n.incompleteDebtNotice),
                        ],
                      ),
                    ),
                    Expanded(
                      child: incompleteDebts.isEmpty
                          ? Center(child: Text(l10n.noIncompleteDebts))
                          : ListView.builder(
                              itemCount: incompleteDebts.length,
                              itemBuilder: (context, index) {
                                final debt = incompleteDebts[index];
                                return ListTile(
                                  leading: const Icon(
                                    Icons.warning_amber_outlined,
                                  ),
                                  title: Text(
                                    cubit.state.merchantNames[debt
                                            .merchantId] ??
                                        l10n.merchantName,
                                  ),
                                  subtitle: Text(
                                    debt.description ?? l10n.amountUnknown,
                                  ),
                                  trailing: TextButton(
                                    onPressed: () async {
                                      await context.push<void>(
                                        '/debts/${debt.id}/edit?merchantId=${debt.merchantId}',
                                      );
                                      if (!context.mounted) return;
                                      await cubit.load();
                                      final latest = cubit.state;
                                      setModalState(() {
                                        incompleteDebts =
                                            latest.incompleteDebts;
                                      });
                                      if (incompleteDebts.isEmpty &&
                                          sheetContext.mounted) {
                                        Navigator.of(sheetContext).pop();
                                      }
                                    },
                                    child: Text(l10n.setAmount),
                                  ),
                                );
                              },
                            ),
                    ),
                    if (incompleteDebts.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: FilledButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: Text(l10n.close),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _pushAndReload(BuildContext context, String location) async {
    final newTransaction = await context.push<NewTransactionReference>(
      location,
    );
    if (!context.mounted) return;
    if (newTransaction != null) {
      setState(() => _newTransaction = newTransaction);
    }
    await context.read<DashboardCubit>().load();
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
    this.emphasize = false,
    this.onTap,
  });

  final String title;
  final int value;
  final Color color;
  final IconData icon;
  final bool emphasize;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              spacing: 5,
              children: [
                Expanded(
                  child: emphasize
                      ? AnimatedSwitcher(
                          key: const ValueKey('dashboard-net-label-switcher'),
                          duration: AppMotion.duration(
                            context,
                            AppMotion.switchDuration,
                          ),
                          switchInCurve: AppMotion.curve,
                          switchOutCurve: AppMotion.curve,
                          child: Text(
                            title,
                            key: ValueKey(title),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  fontWeight: .w700,
                                  color: color,
                                  fontSize: 28,
                                ),
                          ),
                        )
                      : Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                fontWeight: .w700,
                                color:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : Colors.black,
                                fontSize: 16,
                              ),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            AnimatedMoneyText(
              value: value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: emphasize ? 30 : 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
