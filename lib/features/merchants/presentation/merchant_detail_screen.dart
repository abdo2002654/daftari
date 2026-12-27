import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/presentation/ledger_presentation.dart';
import '../../../core/database/app_database.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/storage/receipt_service.dart';
import '../../../core/utils/merchant_normalizer.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/animated_money_text.dart';
import '../../../core/widgets/receipt_image.dart';
import '../../../core/widgets/pending_amount_indicator.dart';
import '../../../core/widgets/press_scale.dart';
import '../../../core/widgets/transaction_insertion_feedback.dart';
import '../../archive/data/archive_repository.dart';
import '../../backup/data/backup_service.dart';
import '../../debts/data/debt_repository.dart';
import '../../payments/data/payment_repository.dart';
import '../../transactions/domain/new_transaction_reference.dart';
import '../data/merchant_repository.dart';
import '../data/statement_export_service.dart';
import 'merchant_detail_cubit.dart';
import 'merchant_transaction_card.dart';
import 'rename_merchant_dialog.dart';
import 'package:daftari/core/domain/ledger_type.dart';

class MerchantDetailScreen extends StatelessWidget {
  const MerchantDetailScreen({super.key, required this.merchantId});

  final int merchantId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<Merchant?>(
      future: getIt<MerchantRepository>().getById(merchantId),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final merchant = snapshot.data;
        if (snapshot.hasError || merchant == null) {
          return Scaffold(body: Center(child: Text(l10n.recordsLoadFailed)));
        }
        final resolvedLedger = LedgerType.tryFromDatabaseName(
          merchant.ledgerType,
        );
        if (snapshot.hasError || resolvedLedger == null) {
          return Scaffold(body: Center(child: Text(l10n.recordsLoadFailed)));
        }
        return _buildForLedger(context, resolvedLedger);
      },
    );
  }

  Widget _buildForLedger(BuildContext context, LedgerType resolvedLedger) {
    return BlocProvider(
      create: (_) => MerchantDetailCubit(
        merchantId: merchantId,
        merchantRepository: getIt<MerchantRepository>(),
        debtRepository: getIt<DebtRepository>(),
        paymentRepository: getIt<PaymentRepository>(),
        ledgerType: resolvedLedger,
      )..load(),
      child: _MerchantDetailView(
        merchantId: merchantId,
        ledgerType: resolvedLedger,
      ),
    );
  }
}

class _MerchantDetailView extends StatefulWidget {
  const _MerchantDetailView({
    required this.merchantId,
    required this.ledgerType,
  });

  final int merchantId;
  final LedgerType ledgerType;

  @override
  State<_MerchantDetailView> createState() => _MerchantDetailViewState();
}

class _MerchantDetailViewState extends State<_MerchantDetailView> {
  int get merchantId => widget.merchantId;

  NewTransactionReference? _newTransaction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final presentation = LedgerPresentation.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.merchantDetails,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton.filled(
            style: IconButton.styleFrom(
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? Color(0x55020617)
                  : Color.fromARGB(25, 70, 126, 115),
              foregroundColor: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Color(0xFF020617),
            ),
            tooltip: l10n.amountNotifications,
            onPressed: () {
              final merchant = context
                  .read<MerchantDetailCubit>()
                  .state
                  ?.merchant;
              if (merchant != null) _renameMerchant(context, merchant);
            },
            icon: const Icon(Icons.edit_outlined),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: Theme.of(context).brightness == Brightness.dark
                    ? Color(0xFFDC2626)
                    : Color(0xFFFFA5A5),
                foregroundColor: Theme.of(context).brightness == Brightness.dark
                    ? Color(0xFFFFFFFF)
                    : Color(0xFFDC2626),
              ),
              tooltip: l10n.amountNotifications,
              onPressed: () => _confirmMerchantDelete(context),
              icon: const Icon(Icons.delete_outline),
            ),
          ),
        ],
      ),
      body: BlocBuilder<MerchantDetailCubit, MerchantDetailState?>(
        builder: (context, state) {
          if (state == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final status = state.balance > 0
              ? l10n.due
              : state.balance < 0
              ? l10n.credit
              : l10n.settled;
          final statusColor = state.balance > 0
              ? Theme.of(context).colorScheme.error
              : state.balance < 0
              ? Theme.of(context).brightness == Brightness.dark
                    ? Color(0xFF6EE7B7)
                    : Color(0xFF059669)
              : Theme.of(context).colorScheme.onSurfaceVariant;

          final headerItems = <Widget>[
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.merchant.name,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 8),
                    AnimatedMoneyText(
                      value: state.balance.abs(),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: PressScale(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor:
                            Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFFF87171)
                            : const Color(0xFFB91C1C),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () => _pushAndReload(
                        context,
                        '/debts/new?merchantId=$merchantId',
                      ),
                      child: Text(
                        presentation.addDebtLabel(l10n, widget.ledgerType),
                        style: const TextStyle(fontWeight: FontWeight.w900),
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
                            Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFF34D399)
                            : const Color(0xFF047857),
                        foregroundColor:
                            Theme.of(context).brightness == Brightness.dark
                            ? Colors.black
                            : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () => _pushAndReload(
                        context,
                        '/payments/new?merchantId=$merchantId',
                      ),
                      child: Text(
                        presentation.addPaymentLabel(l10n, widget.ledgerType),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 26),
            OutlinedButton.icon(
              onPressed: () => _mergeMerchant(context, state.merchant),
              icon: const Icon(Icons.merge_type),
              label: Text(l10n.mergeMerchantIntoThis),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _shareStatement(context, state),
              icon: const Icon(Icons.share_outlined),
              label: Text(l10n.shareStatement),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                l10n.timeline,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 26),
          ];

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount:
                headerItems.length +
                (state.timeline.isEmpty ? 1 : state.timeline.length),
            itemBuilder: (context, index) {
              if (index < headerItems.length) return headerItems[index];
              if (state.timeline.isEmpty) {
                return Padding(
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
                );
              }

              final item = state.timeline[index - headerItems.length];
              final entry = item.entry;
              final date = DateTime.tryParse(entry.transactionDate);
              final dateText = date == null
                  ? entry.transactionDate
                  : DateFormat.yMMMd(
                      Localizations.localeOf(context).languageCode,
                    ).format(date);
              final hasReceipt = item.receiptPath != null;
              final receipt = entry.isDebt
                  ? null
                  : hasReceipt
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: ReceiptImage(
                            fileName: item.receiptPath,
                            width: 40,
                            height: 40,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(l10n.viewReceipt),
                      ],
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_a_photo_outlined),
                        const SizedBox(width: 8),
                        Text(l10n.addReceipt),
                      ],
                    );

              final isNewTransaction =
                  _newTransaction?.id == entry.id &&
                  _newTransaction?.isDebt == entry.isDebt;
              final row = MerchantTransactionCard(
                isDebt: entry.isDebt,
                amount: entry.amount,
                date: dateText,
                runningBalance: item.runningBalance,
                note: item.description,
                badge: entry.isDebt && entry.amount == 0
                    ? PendingAmountIndicator(
                        semanticLabel: l10n.incompleteDebtNotice,
                      )
                    : null,
                settlementBadge: item.isSettlementPayment
                    ? _SettlementBadge(label: l10n.settlementComplete)
                    : null,
                receipt: receipt,
                receiptTooltip: hasReceipt ? l10n.viewReceipt : l10n.addReceipt,
                onReceiptTap: entry.isDebt
                    ? null
                    : hasReceipt
                    ? () => showDialog<void>(
                        context: context,
                        builder: (_) => Dialog(
                          child: InteractiveViewer(
                            child: ReceiptImage(
                              fileName: item.receiptPath,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      )
                    : () => _pushAndReload(
                        context,
                        '/payments/${entry.id}/edit?merchantId=$merchantId',
                      ),
                onOpen: () => _pushAndReload(
                  context,
                  '/transactions/${entry.isDebt ? 'debt' : 'payment'}/${entry.id}',
                ),
                onEdit: () => _pushAndReload(
                  context,
                  entry.isDebt
                      ? '/debts/${entry.id}/edit?merchantId=$merchantId'
                      : '/payments/${entry.id}/edit?merchantId=$merchantId',
                ),
                onDelete: () => _confirmDelete(context, item),
                onArchive: item.isSettlementPayment
                    ? () => _archiveSettledAccount(context, entry.id)
                    : null,
              );
              if (!isNewTransaction) return row;
              final transactionReference = _newTransaction!;
              return TransactionInsertionFeedback(
                highlightColor: Theme.of(context).colorScheme.primary,
                onFinished: () {
                  if (_newTransaction != transactionReference) return;
                  setState(() => _newTransaction = null);
                },
                child: row,
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _archiveSettledAccount(
    BuildContext context,
    int paymentId,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final repository = getIt<ArchiveRepository>();
    try {
      final preview = await repository.previewSettlement(
        merchantId: merchantId,
        paymentId: paymentId,
        ledgerType: widget.ledgerType,
      );
      if (!context.mounted) return;
      if (preview == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.archiveSettlementUnavailable)),
        );
        return;
      }

      final locale = Localizations.localeOf(context).languageCode;
      final firstDate = _formatDate(preview.firstTransactionDate, locale);
      final lastDate = _formatDate(preview.lastTransactionDate, locale);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.archiveSettledTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.debtsToArchive(preview.debtCount)),
              Text(l10n.paymentsToArchive(preview.paymentCount)),
              const SizedBox(height: 8),
              Text(l10n.archiveDateRange(firstDate, lastDate)),
              Text(l10n.archiveTotalAmount(Money.format(preview.totalAmount))),
              const SizedBox(height: 8),
              Text(l10n.archiveAfterTransactionsStay),
              const SizedBox(height: 8),
              Text(l10n.archiveRestoreLocation),
            ],
          ),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.archive),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;

      final batch = await repository.archiveSettlement(
        preview,
        ledgerType: widget.ledgerType,
      );
      if (!context.mounted) return;
      await context.read<MerchantDetailCubit>().load();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.archiveSuccess),
          duration: const Duration(seconds: 8),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => _undoArchive(context, batch.id),
          ),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('Settled account archiving failed: $error\n$stackTrace');
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.archiveFailed)));
    }
  }

  Future<void> _undoArchive(BuildContext context, int batchId) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await getIt<ArchiveRepository>().restoreBatch(
        batchId,
        ledgerType: widget.ledgerType,
      );
      if (!context.mounted) return;
      await context.read<MerchantDetailCubit>().load();
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.archiveRestoreSuccess)));
    } catch (error, stackTrace) {
      debugPrint('Settled account undo failed: $error\n$stackTrace');
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.archiveRestoreFailed)));
    }
  }

  String _formatDate(String value, String locale) {
    final date = DateTime.tryParse(value);
    return date == null ? value : DateFormat.yMMMd(locale).format(date);
  }

  Future<void> _shareStatement(
    BuildContext context,
    MerchantDetailState state,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await StatementExportService().shareStatement(
        state: state,
        locale: Localizations.localeOf(context),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.statementShared)));
    } catch (error, stackTrace) {
      debugPrint('Statement export failed: $error\n$stackTrace');
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.statementExportFailed)));
    }
  }

  Future<void> _renameMerchant(BuildContext context, Merchant merchant) async {
    final l10n = AppLocalizations.of(context)!;
    final name = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (_) => RenameMerchantDialog(initialName: merchant.name),
    );
    if (name == null || !context.mounted) return;

    try {
      await getIt<MerchantRepository>().rename(
        merchant.id,
        name,
        ledgerType: widget.ledgerType,
      );
      if (!context.mounted) return;
      await context.read<MerchantDetailCubit>().load();
    } catch (error, stackTrace) {
      debugPrint('Merchant rename failed: $error\n$stackTrace');
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.merchantRenameFailed)));
    }
  }

  Future<void> _mergeMerchant(
    BuildContext context,
    Merchant targetMerchant,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final repository = getIt<MerchantRepository>();
    late final List<Merchant> merchants;
    try {
      merchants = await repository.getAll(ledgerType: widget.ledgerType);
    } catch (error, stackTrace) {
      debugPrint('Loading merchants for merge failed: $error\n$stackTrace');
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.merchantMergeFailed)));
      return;
    }
    if (!context.mounted) return;

    final sourceMerchant = await showDialog<Merchant>(
      context: context,
      builder: (dialogContext) {
        var query = '';
        return StatefulBuilder(
          builder: (context, setState) {
            final normalizedQuery = MerchantNormalizer.normalize(query);
            final candidates = merchants
                .where(
                  (merchant) =>
                      merchant.id != targetMerchant.id &&
                      (normalizedQuery.isEmpty ||
                          MerchantNormalizer.normalize(
                            merchant.name,
                          ).contains(normalizedQuery)),
                )
                .toList(growable: false);
            return AlertDialog(
              title: Text(l10n.mergeMerchantIntoThis),
              content: SizedBox(
                width: double.maxFinite,
                height: MediaQuery.of(context).size.height * 0.55,
                child: Column(
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        labelText: l10n.searchMerchants,
                        prefixIcon: const Icon(Icons.search),
                      ),
                      onChanged: (value) => setState(() => query = value),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: candidates.length,
                        itemBuilder: (context, index) {
                          final merchant = candidates[index];
                          return ListTile(
                            title: Text(merchant.name),
                            onTap: () => Navigator.pop(dialogContext, merchant),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(l10n.cancel),
                ),
              ],
            );
          },
        );
      },
    );
    if (sourceMerchant == null || !context.mounted) return;

    try {
      final preview = await repository.previewMerge(
        targetMerchantId: targetMerchant.id,
        sourceMerchantId: sourceMerchant.id,
        ledgerType: widget.ledgerType,
      );
      if (!context.mounted) return;
      final balanceLabel = preview.resultingBalance > 0
          ? l10n.due
          : preview.resultingBalance < 0
          ? l10n.credit
          : l10n.settled;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.confirm),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.merchantMergePreview),
              const SizedBox(height: 12),
              Text('${l10n.debtsToMove}: ${preview.debtCount}'),
              Text('${l10n.paymentsToMove}: ${preview.paymentCount}'),
              Text(
                '${l10n.balanceAfterMerge}: '
                '${Money.format(preview.resultingBalance.abs())} '
                '($balanceLabel)',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.mergeMerchant),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;

      await BackupService().createLocalBackup();
      await repository.mergeInto(
        targetMerchantId: targetMerchant.id,
        sourceMerchantId: sourceMerchant.id,
        ledgerType: widget.ledgerType,
      );
      if (!context.mounted) return;
      await context.read<MerchantDetailCubit>().load();
    } catch (error, stackTrace) {
      debugPrint('Merchant merge failed: $error\n$stackTrace');
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.merchantMergeFailed)));
    }
  }

  Future<void> _pushAndReload(BuildContext context, String location) async {
    final newTransaction = await context.push<NewTransactionReference>(
      location,
    );
    if (!context.mounted) return;
    if (newTransaction != null) {
      setState(() => _newTransaction = newTransaction);
    }
    await context.read<MerchantDetailCubit>().load();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    MerchantTimelineItem item,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final entry = item.entry;
    final isDebt = entry.isDebt;
    final amount = isDebt && entry.amount == 0
        ? l10n.amountUnknown
        : Money.format(entry.amount);
    final transactionDate = DateTime.tryParse(entry.transactionDate);
    final dateText = transactionDate == null
        ? entry.transactionDate
        : DateFormat.yMMMd(
            Localizations.localeOf(context).languageCode,
          ).format(transactionDate);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.confirm),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isDebt ? l10n.deleteDebtConfirm : l10n.deletePaymentConfirm),
            const SizedBox(height: 8),
            Text(isDebt ? l10n.debtType : l10n.paymentType),
            Text('${l10n.amount}: $amount'),
            Text('${l10n.transactionDate}: $dateText'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    if (isDebt) {
      await getIt<DebtRepository>().delete(
        entry.id,
        ledgerType: widget.ledgerType,
      );
    } else {
      await getIt<PaymentRepository>().delete(
        entry.id,
        ledgerType: widget.ledgerType,
      );
      await ReceiptService().deleteIfUnused(
        receiptPath: item.receiptPath,
        isStillUsed: (path) => getIt<PaymentRepository>().isReceiptUsed(
          path,
          ledgerType: widget.ledgerType,
        ),
      );
    }
    if (!context.mounted) return;
    await context.read<MerchantDetailCubit>().load();
  }

  Future<void> _confirmMerchantDelete(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.confirm),
        content: Text(l10n.deleteMerchantConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await getIt<MerchantRepository>().deleteIfUnused(
        merchantId,
        ledgerType: widget.ledgerType,
      );
      if (context.mounted) context.pop();
    } on StateError {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.merchantHasRecords)));
    }
  }
}

class _SettlementBadge extends StatelessWidget {
  const _SettlementBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_outline, size: 16, color: colors.tertiary),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.onTertiaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
