import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../app/localization/app_localizations.dart';
import '../../../../app/presentation/ledger_presentation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/storage/receipt_service.dart';
import '../../../../core/utils/date_only.dart';
import '../../../../core/utils/merchant_normalizer.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/receipt_image.dart';
import '../../merchants/data/merchant_repository.dart';
import '../data/payment_repository.dart';
import '../../transactions/domain/new_transaction_reference.dart';
import 'package:daftari/core/domain/ledger_type.dart';
import '../../../core/utils/phone_number_normalizer.dart';

class PaymentFormScreen extends StatefulWidget {
  const PaymentFormScreen({
    super.key,
    required this.ledgerType,
    this.merchantId,
    this.paymentId,
  });

  final int? merchantId;
  final int? paymentId;
  final LedgerType ledgerType;

  @override
  State<PaymentFormScreen> createState() => _PaymentFormScreenState();
}

class _PaymentFormScreenState extends State<PaymentFormScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  List<Merchant> _merchants = const [];
  int? _selectedMerchantId;
  bool _amountTouched = false;
  String? _receiptPath;
  String? _oldReceiptPath;
  bool _saving = false;
  DateTime _transactionDate = DateOnly.today();
  final _receiptService = ReceiptService();

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_onAmountChanged);
    _loadMerchantNames();
    _loadExistingPayment();
  }

  void _onAmountChanged() {
    if (mounted) setState(() => _amountTouched = true);
  }

  Future<void> _loadExistingPayment() async {
    if (widget.paymentId == null) return;
    final payments = await getIt<PaymentRepository>().getAll(
      ledgerType: widget.ledgerType,
    );
    if (!mounted) return;
    for (final payment in payments) {
      if (payment.id == widget.paymentId) {
        setState(() {
          _amountController.text = '${payment.amount}';
          _descriptionController.text = payment.description ?? '';
          _transactionDate = DateOnly.fromStorage(payment.transactionDate);
          _receiptPath = payment.receiptPath;
          _oldReceiptPath = payment.receiptPath;
        });
        break;
      }
    }
  }

  Future<void> _loadMerchantNames() async {
    final merchants = await getIt<MerchantRepository>().getAll(
      ledgerType: widget.ledgerType,
    );
    if (!mounted) return;
    setState(() => _merchants = merchants);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final amount = Money.parse(_amountController.text);
    if (amount == null || amount <= 0) {
      setState(() => _amountTouched = true);
      return;
    }
    if (widget.ledgerType == LedgerType.receivable &&
        _phoneController.text.trim().isNotEmpty &&
        normalizePhoneNumber(_phoneController.text) == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('رقم الهاتف غير صالح')));
      return;
    }
    if (widget.merchantId == null &&
        _selectedMerchantId == null &&
        _nameController.text.trim().isEmpty) {
      return;
    }

    try {
      final merchantId = await _resolveMerchantId();
      if (merchantId == null) return;
      if (mounted) setState(() => _saving = true);
      if (widget.paymentId == null) {
        final payment = await getIt<PaymentRepository>().create(
          merchantId: merchantId,
          amount: amount,
          description: _descriptionController.text,
          receiptPath: _receiptPath,
          transactionDate: _transactionDate,
          ledgerType: widget.ledgerType,
        );
        unawaited(HapticFeedback.lightImpact());
        if (mounted) {
          context.pop<NewTransactionReference>(
            NewTransactionReference(id: payment.id, isDebt: false),
          );
        }
      } else {
        final oldReceiptPath = _oldReceiptPath;
        await getIt<PaymentRepository>().update(
          id: widget.paymentId!,
          amount: amount,
          description: _descriptionController.text,
          receiptPath: _receiptPath,
          updateReceiptPath: true,
          transactionDate: _transactionDate,
          ledgerType: widget.ledgerType,
        );
        if (oldReceiptPath != null && oldReceiptPath != _receiptPath) {
          await _receiptService.deleteIfUnused(
            receiptPath: oldReceiptPath,
            isStillUsed: (path) => getIt<PaymentRepository>().isReceiptUsed(
              path,
              excludeId: widget.paymentId,
              ledgerType: widget.ledgerType,
            ),
          );
        }
        if (mounted) context.pop();
      }
    } catch (error, stackTrace) {
      debugPrint('Payment save failed: $error\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _selectTransactionDate() async {
    final today = DateOnly.today();
    final initialDate = _transactionDate.isAfter(today)
        ? today
        : _transactionDate;
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1),
      lastDate: today,
    );
    if (!mounted || selectedDate == null) return;
    setState(
      () => _transactionDate = DateOnly.fromStorage(
        DateOnly.toStorage(selectedDate),
      ),
    );
  }

  Future<int?> _resolveMerchantId() async {
    if (widget.merchantId != null) return widget.merchantId;
    if (_selectedMerchantId != null) return _selectedMerchantId;

    final repository = getIt<MerchantRepository>();
    final matches = await repository.findMatches(
      _nameController.text,
      ledgerType: widget.ledgerType,
    );
    if (!mounted) return null;
    if (matches.isNotEmpty) return matches.first.id;
    return (await repository.create(
      _nameController.text,
      ledgerType: widget.ledgerType,
      phone:
          widget.ledgerType == LedgerType.receivable &&
              _phoneController.text.trim().isNotEmpty
          ? normalizePhoneNumber(_phoneController.text)
          : null,
    )).id;
  }

  Future<void> _pickReceipt(ImageSource source) async {
    final path = source == ImageSource.camera
        ? await _receiptService.captureFromCamera()
        : await _receiptService.pickFromGallery();
    if (!mounted || path == null) return;
    setState(() => _receiptPath = path);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final presentation = LedgerPresentation.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.paymentId == null
              ? presentation.addPaymentLabel(l10n, widget.ledgerType)
              : l10n.edit,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          if (widget.merchantId == null)
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Autocomplete<Merchant>(
                  displayStringForOption: (merchant) => merchant.name,
                  optionsBuilder: (textEditingValue) {
                    final query = MerchantNormalizer.normalize(
                      textEditingValue.text,
                    );
                    if (query.isEmpty ||
                        _merchants.any(
                          (merchant) =>
                              MerchantNormalizer.normalize(merchant.name) ==
                              query,
                        )) {
                      return const <Merchant>[];
                    }
                    return _merchants.where(
                      (merchant) => MerchantNormalizer.normalize(
                        merchant.name,
                      ).contains(query),
                    );
                  },
                  onSelected: (merchant) {
                    _nameController.text = merchant.name;
                    _selectedMerchantId = merchant.id;
                  },
                  fieldViewBuilder:
                      (context, controller, focusNode, onFieldSubmitted) {
                        _nameController.text = controller.text;
                        return TextField(
                          key: const Key('payment-merchant-name-field'),
                          controller: controller,
                          focusNode: focusNode,
                          onChanged: (value) {
                            setState(() {
                              _nameController.text = value;
                              _selectedMerchantId = null;
                            });
                          },
                          decoration: InputDecoration(
                            labelText: l10n.merchantName,
                            prefixIcon: const Icon(Icons.storefront_outlined),
                          ),
                        );
                      },
                ),
              ),
            ),
          const SizedBox(height: 12),
          if (widget.ledgerType == LedgerType.receivable)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'رقم هاتف العميل',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                key: const Key('payment-amount-field'),
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.amount,
                  errorText:
                      _amountTouched &&
                          ((Money.parse(_amountController.text) ?? 0) <= 0)
                      ? l10n.positiveAmountRequired
                      : null,
                  prefixIcon: const Icon(Icons.payments_outlined),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: Text(l10n.transactionDate),
                    subtitle: Text(
                      DateFormat.yMMMd(
                        Localizations.localeOf(context).languageCode,
                      ).format(_transactionDate),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _selectTransactionDate,
                  ),
                  const Divider(height: 1, indent: 8, endIndent: 8),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
                    child: TextField(
                      controller: _descriptionController,
                      decoration: InputDecoration(
                        labelText: l10n.description,
                        prefixIcon: const Icon(Icons.notes_outlined),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        l10n.addReceipt,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  if (_receiptPath != null) ...[
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ReceiptImage(
                        fileName: _receiptPath,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickReceipt(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: Text(l10n.fromGallery),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickReceipt(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: Text(l10n.fromCamera),
                        ),
                      ),
                    ],
                  ),
                  if (_receiptPath != null) ...[
                    const SizedBox(height: 4),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        onPressed: () => setState(() => _receiptPath = null),
                        icon: const Icon(Icons.delete_outline),
                        label: Text(l10n.removeReceipt),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('payment-form-submit-button'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed:
                _saving ||
                    (Money.parse(_amountController.text) ?? 0) <= 0 ||
                    (widget.merchantId == null &&
                        _selectedMerchantId == null &&
                        _nameController.text.trim().isEmpty)
                ? null
                : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_rounded),
            label: Text(
              widget.paymentId == null
                  ? presentation.addPaymentLabel(l10n, widget.ledgerType)
                  : l10n.save,
            ),
          ),
        ],
      ),
    );
  }
}
