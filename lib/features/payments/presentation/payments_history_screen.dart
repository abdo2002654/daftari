import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../core/database/app_database.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/receipt_image.dart';
import '../../merchants/data/merchant_repository.dart';
import '../data/payment_repository.dart';
import 'package:daftari/core/domain/ledger_type.dart';

class PaymentsHistoryScreen extends StatefulWidget {
  const PaymentsHistoryScreen({super.key});

  @override
  State<PaymentsHistoryScreen> createState() => _PaymentsHistoryScreenState();
}

class _PaymentsHistoryScreenState extends State<PaymentsHistoryScreen> {
  late Future<List<_PaymentHistoryItem>> _payments;

  @override
  void initState() {
    super.initState();
    _payments = _loadPayments();
  }

  Future<List<_PaymentHistoryItem>> _loadPayments() async {
    final results = await Future.wait([
      getIt<PaymentRepository>().getAll(ledgerType: LedgerType.payable),
      getIt<MerchantRepository>().getAll(ledgerType: LedgerType.payable),
    ]);
    final payments = results[0] as List<Payment>;
    final merchants = results[1] as List<Merchant>;
    final merchantNames = {
      for (final merchant in merchants) merchant.id: merchant.name,
    };

    return [
      for (final payment in payments)
        _PaymentHistoryItem(
          payment: payment,
          merchantName: merchantNames[payment.merchantId] ?? '',
        ),
    ];
  }

  void _retry() {
    setState(() {
      _payments = _loadPayments();
    });
  }

  Future<void> _editPayment(int paymentId) async {
    await context.push<void>('/payments/$paymentId/edit');
    if (!mounted) return;
    setState(() {
      _payments = _loadPayments();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.payments)),
      body: FutureBuilder<List<_PaymentHistoryItem>>(
        future: _payments,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.recordsLoadFailed),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _retry,
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.retry),
                  ),
                ],
              ),
            );
          }
          final payments = snapshot.data!;
          if (payments.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_outlined,
              illustrationAsset: 'assets/illustrations/empty_transactions.svg',
              title: l10n.noPayments,
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: payments.length,
            itemBuilder: (context, index) {
              final item = payments[index];
              final payment = item.payment;
              final date = DateTime.tryParse(payment.transactionDate);
              final dateText = date == null
                  ? payment.transactionDate
                  : DateFormat.yMMMd(
                      Localizations.localeOf(context).languageCode,
                    ).format(date);
              return Card(
                child: ListTile(
                  leading: payment.receiptPath != null
                      ? GestureDetector(
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (_) => Dialog(
                              child: InteractiveViewer(
                                child: ReceiptImage(
                                  fileName: payment.receiptPath,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: ReceiptImage(
                              fileName: payment.receiptPath,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                            ),
                          ),
                        )
                      : IconButton.filled(
                          style: IconButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                            backgroundColor:
                                Theme.of(context).brightness == Brightness.dark
                                ? Color(0xFFC4C4C4)
                                : Color(0xFF383838),
                            foregroundColor:
                                Theme.of(context).brightness == Brightness.dark
                                ? Color(0xFF383838)
                                : Color(0xFFC4C4C4),
                            padding: EdgeInsets.all(12),
                            minimumSize: Size.zero,
                          ),
                          tooltip: l10n.addReceipt,
                          icon: Icon(Icons.add_a_photo_outlined, size: 25),
                          onPressed: () => _editPayment(payment.id),
                        ),
                  title: Text(
                    item.merchantName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    [
                      dateText,
                      if (payment.description != null &&
                          payment.description!.isNotEmpty)
                        payment.description!,
                    ].join('\n'),
                  ),
                  trailing: Text(
                    Money.format(payment.amount),
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () =>
                      context.push('/transactions/payment/${payment.id}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _PaymentHistoryItem {
  const _PaymentHistoryItem({
    required this.payment,
    required this.merchantName,
  });

  final Payment payment;
  final String merchantName;
}
