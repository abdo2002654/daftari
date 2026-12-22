import 'package:flutter/material.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../core/utils/money.dart';

class MerchantTransactionCard extends StatelessWidget {
  const MerchantTransactionCard({
    super.key,
    required this.isDebt,
    required this.amount,
    required this.date,
    required this.runningBalance,
    this.onOpen,
    this.onEdit,
    this.onDelete,
    this.note,
    this.badge,
    this.settlementBadge,
    this.receipt,
    this.receiptTooltip,
    this.onReceiptTap,
    this.onArchive,
    this.readOnly = false,
  });

  final bool isDebt;
  final int amount;
  final String date;
  final int runningBalance;
  final String? note;
  final Widget? badge;
  final Widget? settlementBadge;
  final Widget? receipt;
  final String? receiptTooltip;
  final VoidCallback? onOpen;
  final VoidCallback? onReceiptTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onArchive;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final amountColor = isDebt
        ? theme.colorScheme.error
        : theme.brightness == Brightness.dark
        ? const Color(0xFF6EE7B7)
        : const Color(0xFF059669);
    final amountText = isDebt && amount == 0
        ? l10n.amountUnknown
        : '${isDebt ? '+' : '-'}${Money.format(amount)}';
    final noteText = note;
    final badgeContent = badge;
    final settlementBadgeContent = settlementBadge;
    final receiptContent = receipt;
    Color color = isDebt
        ? Color(0x22EF4444)
        : (onArchive != null ? Color(0x22A855F7) : Color(0x2205B784));

    return Card(
      color: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: readOnly ? null : onOpen,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            if (badgeContent != null) ...[
                              badgeContent,
                              const SizedBox(width: 8),
                            ],
                            Icon(
                              isDebt
                                  ? Icons.arrow_downward
                                  : Icons.arrow_upward,
                              color: amountColor,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                isDebt ? l10n.debtType : l10n.paymentType,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          amountText,
                          textAlign: TextAlign.end,
                          softWrap: true,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 26,
                            color: amountColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (settlementBadgeContent != null) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: settlementBadgeContent,
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    date,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (noteText != null && noteText.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      noteText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (receiptContent != null) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: InkWell(
                        onTap: onReceiptTap,
                        borderRadius: BorderRadius.circular(8),
                        child: Tooltip(
                          message: receiptTooltip ?? '',
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: receiptContent,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    l10n.balanceAfterTransaction(Money.format(runningBalance)),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!readOnly &&
              (onEdit != null || onDelete != null || onArchive != null))
            const Divider(height: 1),
          if (!readOnly &&
              (onEdit != null || onDelete != null || onArchive != null))
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (onEdit != null || onDelete != null)
                    if (onEdit != null)
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: Color(0xFF047857),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined),
                      ),
                  if (onEdit != null && onDelete != null)
                    const SizedBox(width: 8),
                  if (onDelete != null)
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: Color(0xFFB91C1C),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline),
                    ),
                  const SizedBox(width: 8),
                  if (onArchive != null) ...[
                    if (onEdit != null || onDelete != null)
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: Color(0xFF4F46E5),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: onArchive,
                        icon: const Icon(Icons.archive_outlined),
                      ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
