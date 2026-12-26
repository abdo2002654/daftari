import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/empty_state.dart';
import '../data/archive_repository.dart';
import 'package:daftari/core/domain/ledger_type.dart';

class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({super.key});

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  late Future<List<ArchiveMerchantGroup>> _groups;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _groups = getIt<ArchiveRepository>().batchesGroupedByMerchant(ledgerType: LedgerType.payable);
  }

  void _search(String query) {
    _query = query;
    setState(() {
      _groups = getIt<ArchiveRepository>().batchesGroupedByMerchant(
        searchQuery: query, ledgerType: LedgerType.payable);
    });
  }

  Future<void> _openBatch(int batchId) async {
    await context.push<void>('/settings/archive/$batchId');
    if (!mounted) return;
    _search(_query);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.archive)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                labelText: l10n.archiveSearch,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: _search,
            ),
          ),
          Expanded(
            child: FutureBuilder<List<ArchiveMerchantGroup>>(
              future: _groups,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l10n.archiveLoadFailed),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () => _search(_query),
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
                final groups = snapshot.data!;
                if (groups.isEmpty) {
                  return EmptyState(
                    icon: Icons.archive_outlined,
                    title: l10n.archiveEmpty,
                    description: l10n.archiveEmptyDescription,
                  );
                }
                final rows = [
                  for (final group in groups) ...[
                    _ArchiveListRow.header(group.merchant.name),
                    for (final batch in group.batches)
                      _ArchiveListRow.batch(batch),
                  ],
                ];
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: rows.length,
                  itemBuilder: (context, index) {
                    final row = rows[index];
                    if (row.merchantName != null) {
                      return Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          4,
                          16,
                          4,
                          8,
                        ),
                        child: Text(
                          row.merchantName!,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      );
                    }
                    return _ArchiveBatchTile(
                      summary: row.summary!,
                      onTap: () => _openBatch(row.summary!.batch.id),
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
}

class _ArchiveListRow {
  const _ArchiveListRow.header(this.merchantName) : summary = null;
  const _ArchiveListRow.batch(this.summary) : merchantName = null;

  final String? merchantName;
  final ArchiveBatchSummary? summary;
}

class _ArchiveBatchTile extends StatelessWidget {
  const _ArchiveBatchTile({required this.summary, required this.onTap});

  final ArchiveBatchSummary summary;
  final VoidCallback onTap;

  String _date(String value, String locale) {
    final date = DateTime.tryParse(value);
    return date == null ? value : DateFormat.yMMMd(locale).format(date);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final batch = summary.batch;
    return Card(
      child: ListTile(
        minVerticalPadding: 12,
        leading: const Icon(Icons.archive_outlined),
        title: Text(
          l10n.archiveDateRange(
            _date(batch.firstTransactionDate, locale),
            _date(batch.lastTransactionDate, locale),
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.archiveTransactionsCount(batch.recordCount)),
              Text(l10n.archiveSettledTotal(Money.format(batch.totalAmount))),
              Text(l10n.archiveArchivedAt(_date(batch.archivedAt, locale))),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
