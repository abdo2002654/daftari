import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/pending_amount_indicator.dart';
import '../../../core/widgets/receipt_image.dart';
import '../data/archive_repository.dart';
import '../data/archive_service.dart';
import '../../merchants/presentation/merchant_transaction_card.dart';
import 'package:daftari/core/domain/ledger_type.dart';

class ArchiveBatchScreen extends StatefulWidget {
  const ArchiveBatchScreen({super.key, required this.batchId});

  final int batchId;

  @override
  State<ArchiveBatchScreen> createState() => _ArchiveBatchScreenState();
}

class _ArchiveBatchScreenState extends State<ArchiveBatchScreen> {
  late Future<ArchiveBatchDetails> _details;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _details = getIt<ArchiveRepository>().batchDetails(widget.batchId, ledgerType: LedgerType.payable);
  }

  String _date(String value, String locale) {
    final date = DateTime.tryParse(value);
    return date == null ? value : DateFormat.yMMMd(locale).format(date);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.archive)),
      body: FutureBuilder<ArchiveBatchDetails>(
        future: _details,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.archiveBatchLoadFailed),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => setState(_load),
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.retry),
                  ),
                ],
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final details = snapshot.data!;
          final locale = Localizations.localeOf(context).languageCode;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: details.transactions.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return _BatchHeader(
                  details: details,
                  dateRange: l10n.archiveDateRange(
                    _date(details.batch.firstTransactionDate, locale),
                    _date(details.batch.lastTransactionDate, locale),
                  ),
                  archivedDate: l10n.archiveArchivedAt(
                    _date(details.batch.archivedAt, locale),
                  ),
                  onRestore: () => _confirmRestore(context),
                  onDelete: () => _confirmPermanentDelete(context, details),
                );
              }
              final item = details.transactions[index - 1];
              final entry = item.position.entry;
              final date = _date(entry.transactionDate, locale);
              final receiptPath = item.receiptPath;
              final hasReceipt = receiptPath != null;
              return MerchantTransactionCard(
                isDebt: entry.isDebt,
                amount: entry.amount,
                date: date,
                runningBalance: item.position.runningBalance,
                note: item.description,
                readOnly: true,
                badge: entry.isDebt && entry.amount == 0
                    ? PendingAmountIndicator(
                        semanticLabel: l10n.incompleteDebtNotice,
                      )
                    : null,
                receipt: hasReceipt
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: ReceiptImage(
                              fileName: receiptPath,
                              width: 40,
                              height: 40,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(l10n.viewReceipt),
                        ],
                      )
                    : null,
                receiptTooltip: hasReceipt ? l10n.viewReceipt : null,
                onReceiptTap: hasReceipt
                    ? () => showDialog<void>(
                        context: context,
                        builder: (_) => Dialog(
                          child: InteractiveViewer(
                            child: ReceiptImage(
                              fileName: receiptPath,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      )
                    : null,
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _confirmRestore(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.archiveRestoreTitle),
        content: Text(l10n.archiveRestoreConfirmation),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.archiveRestore),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await getIt<ArchiveRepository>().restoreBatch(widget.batchId, ledgerType: LedgerType.payable);
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.archiveRestoreSuccess)));
      context.pop();
    } catch (error, stackTrace) {
      debugPrint('Archive restoration failed: $error\n$stackTrace');
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.archiveRestoreFailed)));
    }
  }

  Future<void> _confirmPermanentDelete(
    BuildContext context,
    ArchiveBatchDetails details,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.archivePermanentDeleteTitle),
        content: Text(
          l10n.archivePermanentDeleteWarning(
            details.debtCount,
            details.paymentCount,
          ),
        ),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.delete_forever_outlined),
            label: Text(l10n.archivePermanentDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await getIt<ArchiveService>().permanentlyDeleteBatch(widget.batchId);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.archivePermanentDeleteSuccess)),
      );
      context.pop();
    } on ArchiveBackupException catch (error, stackTrace) {
      debugPrint(
        'Archive safety backup rejected deletion: $error\n$stackTrace',
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.archiveBackupFailed)));
    } catch (error, stackTrace) {
      debugPrint('Permanent archive deletion failed: $error\n$stackTrace');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.archivePermanentDeleteFailed)),
      );
    }
  }
}

class _BatchHeader extends StatelessWidget {
  const _BatchHeader({
    required this.details,
    required this.dateRange,
    required this.archivedDate,
    required this.onRestore,
    required this.onDelete,
  });

  final ArchiveBatchDetails details;
  final String dateRange;
  final String archivedDate;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              details.merchant.name,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(dateRange),
            Text(
              l10n.archiveTransactionsCount(
                details.debtCount + details.paymentCount,
              ),
            ),
            Text(l10n.debtsToArchive(details.debtCount)),
            Text(l10n.paymentsToArchive(details.paymentCount)),
            Text(
              l10n.archiveSettledTotal(Money.format(details.batch.totalAmount)),
            ),
            Text(archivedDate),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: onRestore,
              icon: const Icon(Icons.unarchive_outlined),
              label: Text(l10n.archiveRestore),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
                side: BorderSide(color: Theme.of(context).colorScheme.error),
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: onDelete,
              icon: const Icon(Icons.delete_forever_outlined),
              label: Text(l10n.archivePermanentDelete),
            ),
          ],
        ),
      ),
    );
  }
}
