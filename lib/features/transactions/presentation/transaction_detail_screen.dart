import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/presentation/ledger_presentation.dart';
import '../../../core/database/app_database.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/storage/receipt_service.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/receipt_image.dart';
import '../../debts/data/debt_repository.dart';
import '../../debts/domain/debt_item.dart';
import '../../merchants/data/merchant_repository.dart';
import '../../payments/data/payment_repository.dart';
import '../data/transaction_pdf_builder.dart';
import 'package:daftari/core/domain/ledger_type.dart';

class TransactionDetailScreen extends StatefulWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
    required this.isDebt,
    this.pdfBuilder = const TransactionPdfBuilder(),
  });

  final int transactionId;
  final bool isDebt;
  final TransactionPdfBuilder pdfBuilder;

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  late Future<_TransactionDetails?> _details;
  bool _isDeleting = false;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _details = _loadDetails();
  }

  Future<_TransactionDetails?> _loadDetails() async {
    final merchantRepository = getIt<MerchantRepository>();
    late int merchantId;
    late int amount;
    late String transactionDate;
    String? description;
    String? receiptPath;
    var isArchived = false;
    var items = <DebtItem>[];
    late LedgerType ledger;

    if (widget.isDebt) {
      final repository = getIt<DebtRepository>();
      final unscoped = await repository.getByIdAcrossLedgers(
        widget.transactionId,
      );
      if (unscoped == null) return null;
      merchantId = unscoped.merchantId;
      final merchant = await merchantRepository.getById(merchantId);
      if (merchant == null) return null;
      ledger = LedgerType.fromDatabaseName(merchant.ledgerType);
      final transaction = await repository.getById(
        widget.transactionId,
        ledgerType: ledger,
      );
      if (transaction == null) return null;
      amount = transaction.amount;
      description = transaction.description;
      transactionDate = transaction.transactionDate;
      isArchived =
          transaction.archiveBatchId != null || transaction.archivedAt != null;
      items = await repository.getItemsForDebt(transaction.id);
    } else {
      final repository = getIt<PaymentRepository>();
      final unscoped = await repository.getByIdAcrossLedgers(
        widget.transactionId,
      );
      if (unscoped == null) return null;
      merchantId = unscoped.merchantId;
      final merchant = await merchantRepository.getById(merchantId);
      if (merchant == null) return null;
      ledger = LedgerType.fromDatabaseName(merchant.ledgerType);
      final transaction = await repository.getById(
        widget.transactionId,
        ledgerType: ledger,
      );
      if (transaction == null) return null;
      amount = transaction.amount;
      description = transaction.description;
      receiptPath = transaction.receiptPath;
      transactionDate = transaction.transactionDate;
      isArchived =
          transaction.archiveBatchId != null || transaction.archivedAt != null;
    }

    final merchant = await merchantRepository.getById(merchantId);
    if (merchant == null) return null;
    final merchantName = merchant.name;
    final resolvedLedger = ledger;

    return _TransactionDetails(
      merchantName: merchantName,
      merchantId: merchantId,
      amount: amount,
      description: description,
      receiptPath: receiptPath,
      transactionDate: transactionDate,
      items: items,
      isArchived: isArchived,
      ledgerType: resolvedLedger,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final ledgerPresentation = LedgerPresentation.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.transactionDetails),
        actions: [
          FutureBuilder<_TransactionDetails?>(
            future: _details,
            builder: (context, snapshot) {
              final details = snapshot.data;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: l10n.shareTransaction,
                    onPressed: details == null || _isSharing
                        ? null
                        : () => _shareTransaction(context),
                    icon: _isSharing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.share_outlined),
                  ),
                  if (details != null && !details.isArchived) ...[
                    IconButton(
                      tooltip: l10n.editTransaction,
                      onPressed: _isDeleting || _isSharing
                          ? null
                          : () => _editTransaction(context),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: l10n.delete,
                      onPressed: _isDeleting || _isSharing
                          ? null
                          : () => _showDetailsActions(context),
                      icon: const Icon(Icons.delete_outline),
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<_TransactionDetails?>(
        future: _details,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(l10n.transactionLoadFailed));
          }
          final details = snapshot.data;
          if (details == null) {
            return Center(child: Text(l10n.transactionNotFound));
          }

          final parsedDate = DateTime.tryParse(details.transactionDate);
          final dateText = parsedDate == null
              ? details.transactionDate
              : DateFormat.yMMMd(
                  Localizations.localeOf(context).languageCode,
                ).format(parsedDate);
          final amountText = widget.isDebt && details.amount == 0
              ? l10n.amountUnknown
              : Money.format(details.amount);
          final theme = Theme.of(context);
          final amountColor = widget.isDebt
              ? theme.colorScheme.error
              : theme.brightness == Brightness.dark
              ? const Color(0xFF6EE7B7)
              : const Color(0xFF059669);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      key: const Key('transaction-detail-summary-card'),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              details.merchantName,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              amountText,
                              key: const Key('transaction-detail-amount'),
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: amountColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              dateText,
                              key: const Key('transaction-detail-date'),
                              style: theme.textTheme.bodyLarge,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(
                                  widget.isDebt
                                      ? Icons.arrow_downward
                                      : Icons.arrow_upward,
                                  color: amountColor,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  widget.isDebt
                                      ? ledgerPresentation.debtTypeLabel(
                                          l10n,
                                          details.ledgerType,
                                        )
                                      : ledgerPresentation.paymentTypeLabel(
                                          l10n,
                                          details.ledgerType,
                                        ),
                                  key: const Key('transaction-detail-label'),
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                            if (details.description?.isNotEmpty == true) ...[
                              const SizedBox(height: 8),
                              Text(
                                details.description!,
                                key: const Key('transaction-detail-note'),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (details.items.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(l10n.products, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      _DebtItemsTable(
                        items: details.items,
                        totalAmount: details.amount,
                      ),
                    ],
                    if (details.receiptPath != null) ...[
                      const SizedBox(height: 20),
                      Text(
                        l10n.viewReceipt,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: GestureDetector(
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => Dialog(
                              child: InteractiveViewer(
                                child: ReceiptImage(
                                  fileName: details.receiptPath,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: ReceiptImage(
                              fileName: details.receiptPath,
                              height: 220,
                              width: 320,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _shareTransaction(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isSharing = true);
    try {
      final details = await _details;
      if (details == null) return;
      await widget.pdfBuilder.shareTransaction(
        transaction: TransactionPdfData(
          merchantName: details.merchantName,
          transactionDate: details.transactionDate,
          isDebt: widget.isDebt,
          amount: details.amount,
          description: details.description,
          items: details.items,
        ),
        locale: locale,
        l10n: l10n,
      );
    } catch (error, stackTrace) {
      debugPrint('Transaction PDF share failed: $error\n$stackTrace');
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.transactionPdfFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _showDetailsActions(BuildContext context) async {
    final details = await _loadDetailsForAction();
    if (!mounted || !context.mounted || details == null) return;
    await _confirmDelete(context, details);
  }

  Future<_TransactionDetails?> _loadDetailsForAction() async {
    try {
      return await _details;
    } catch (error, stackTrace) {
      debugPrint('Transaction details load failed: $error\n$stackTrace');
      if (!mounted) return null;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.transactionLoadFailed)));
      return null;
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    _TransactionDetails details,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final date = DateTime.tryParse(details.transactionDate);
    final dateText = date == null
        ? details.transactionDate
        : DateFormat.yMMMd(
            Localizations.localeOf(context).languageCode,
          ).format(date);
    final amount = widget.isDebt && details.amount == 0
        ? l10n.amountUnknown
        : '${widget.isDebt ? '+' : '-'}${Money.format(details.amount)}';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.confirm),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.isDebt
                  ? l10n.deleteDebtConfirm
                  : l10n.deletePaymentConfirm,
            ),
            const SizedBox(height: 8),
            Text('${l10n.merchantName}: ${details.merchantName}'),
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
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || !context.mounted) return;

    setState(() => _isDeleting = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (widget.isDebt) {
        await getIt<DebtRepository>().delete(
          widget.transactionId,
          ledgerType: details.ledgerType,
        );
      } else {
        await getIt<PaymentRepository>().delete(
          widget.transactionId,
          ledgerType: details.ledgerType,
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Transaction delete failed: $error\n$stackTrace');
      if (!mounted) return;
      setState(() => _isDeleting = false);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.transactionDeleteFailed)),
      );
      return;
    }

    if (!mounted || !context.mounted) return;
    context.pop();
    if (!widget.isDebt) {
      try {
        await ReceiptService().deleteIfUnused(
          receiptPath: details.receiptPath,
          isStillUsed: (path) => getIt<PaymentRepository>().isReceiptUsed(
            path,
            ledgerType: details.ledgerType,
          ),
        );
      } catch (error, stackTrace) {
        debugPrint('Payment receipt cleanup failed: $error\n$stackTrace');
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.receiptCleanupFailed)),
        );
      }
    }
  }

  Future<void> _editTransaction(BuildContext context) async {
    final details = await _loadDetailsForAction();
    if (!mounted || !context.mounted || details == null) return;
    final path = widget.isDebt
        ? '/debts/${widget.transactionId}/edit?merchantId=${details.merchantId}'
        : '/payments/${widget.transactionId}/edit?merchantId=${details.merchantId}';
    await context.push<void>(path);
    if (!mounted) return;
    final updatedDetails = _loadDetails();
    setState(() {
      _details = updatedDetails;
    });
  }
}

class _TransactionDetails {
  const _TransactionDetails({
    required this.merchantName,
    required this.merchantId,
    required this.amount,
    required this.description,
    required this.receiptPath,
    required this.transactionDate,
    required this.items,
    required this.isArchived,
    required this.ledgerType,
  });

  final String merchantName;
  final int merchantId;
  final int amount;
  final String? description;
  final String? receiptPath;
  final String transactionDate;
  final List<DebtItem> items;
  final bool isArchived;
  final LedgerType ledgerType;
}

class _DebtItemsTable extends StatelessWidget {
  const _DebtItemsTable({required this.items, required this.totalAmount});

  final List<DebtItem> items;
  final int totalAmount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final borderColor = theme.dividerColor;
    final tableWidth = 656.0;
    final columns = [
      l10n.numberSign,
      l10n.productName,
      l10n.quantity,
      l10n.unitPrice,
      l10n.lineTotal,
    ];
    return Card(
      key: const Key('transaction-detail-items-table'),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: _row(
                columns,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                color: theme.colorScheme.surfaceContainerHighest,
                borderColor: borderColor,
              ),
            ),
          ),
          SizedBox(
            height: (items.length * 72).clamp(72, 360).toDouble(),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: tableWidth,
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _row(
                      [
                        '${index + 1}',
                        item.name,
                        DebtItemCalculator.formatQuantity(item.quantityMilli),
                        Money.format(item.unitPrice),
                        Money.format(item.lineTotal),
                      ],
                      style: theme.textTheme.bodyMedium,
                      borderColor: borderColor,
                    );
                  },
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: _row(
                ['', l10n.productTotal, '', '', Money.format(totalAmount)],
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                borderColor: borderColor,
                lastCellKey: const Key('transaction-detail-items-total'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(
    List<String> values, {
    required TextStyle? style,
    required Color borderColor,
    Color? color,
    Key? lastCellKey,
  }) {
    const widths = [36.0, 222.0, 100.0, 145.0, 145.0];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: color,
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < values.length; index++)
            SizedBox(
              width: widths[index],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  values[index],
                  key: index == values.length - 1 ? lastCellKey : null,
                  textAlign: index == 1 ? TextAlign.start : TextAlign.center,
                  softWrap: true,
                  style: style,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
