import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/localization/app_localizations.dart';
import '../../../../app/presentation/ledger_presentation.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/utils/app_motion.dart';
import '../../../../core/utils/date_only.dart';
import '../../../../core/utils/merchant_normalizer.dart';
import '../../../../core/utils/money.dart';
import '../../merchants/data/merchant_repository.dart';
import '../data/debt_repository.dart';
import '../../transactions/domain/new_transaction_reference.dart';
import '../domain/debt_item.dart';
import 'package:daftari/core/domain/ledger_type.dart';
import '../../../core/utils/phone_number_normalizer.dart';

class DebtFormScreen extends StatefulWidget {
  const DebtFormScreen({
    super.key,
    required this.ledgerType,
    this.merchantId,
    this.debtId,
  });

  final int? merchantId;
  final int? debtId;
  final LedgerType ledgerType;

  @override
  State<DebtFormScreen> createState() => _DebtFormScreenState();
}

class _DebtFormScreenState extends State<DebtFormScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _productNameController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _unitPriceController = TextEditingController();
  final _productNameFocus = FocusNode();
  final _quantityFocus = FocusNode();
  final _unitPriceFocus = FocusNode();
  List<Merchant> _merchants = const [];
  List<DebtItemInput> _items = const [];
  List<DebtItemSuggestion> _suggestions = const [];
  int? _selectedMerchantId;
  int? _editingItemIndex;
  int? _originalAmount;
  Timer? _suggestionDebounce;
  int _suggestionRequest = 0;
  bool _itemsExpanded = false;
  bool _originalDebtHadItems = false;
  bool _showProductInputError = false;
  bool _amountTouched = false;
  bool _saving = false;
  DateTime _transactionDate = DateOnly.today();

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_onAmountChanged);
    _descriptionController.addListener(_onAmountChanged);
    _loadMerchantNames();
    _loadExistingDebt();
    _productNameController.addListener(_scheduleProductSuggestions);
  }

  void _onAmountChanged() {
    if (mounted) setState(() => _amountTouched = true);
  }

  Future<void> _loadExistingDebt() async {
    if (widget.debtId == null) return;
    final repository = getIt<DebtRepository>();
    final debt = await repository.getById(
      widget.debtId!,
      ledgerType: widget.ledgerType,
    );
    if (!mounted) return;
    if (debt == null) return;
    final items = await repository.getItemsForDebt(debt.id);
    if (!mounted) return;
    setState(() {
      _amountController.text = '${debt.amount}';
      _descriptionController.text = debt.description ?? '';
      _transactionDate = DateOnly.fromStorage(debt.transactionDate);
      _originalAmount = debt.amount;
      _items = [
        for (final item in items)
          DebtItemInput(
            name: item.name,
            quantityMilli: item.quantityMilli,
            unitPrice: item.unitPrice,
          ),
      ];
      _itemsExpanded = _items.isNotEmpty;
      _originalDebtHadItems = _items.isNotEmpty;
      if (_items.isNotEmpty) {
        _amountController.text = '${DebtItemCalculator.total(_items)}';
      }
    });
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
    _suggestionDebounce?.cancel();
    _productNameController.removeListener(_scheduleProductSuggestions);
    _productNameController.dispose();
    _quantityController.dispose();
    _unitPriceController.dispose();
    _productNameFocus.dispose();
    _quantityFocus.dispose();
    _unitPriceFocus.dispose();
    _amountController.removeListener(_onAmountChanged);
    _descriptionController.removeListener(_onAmountChanged);
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (_editingItemIndex != null || _hasPendingProductInput) {
      setState(() => _showProductInputError = true);
      if (_productNameController.text.trim().isEmpty) {
        _productNameFocus.requestFocus();
      } else {
        _unitPriceFocus.requestFocus();
      }
      return;
    }
    final enteredAmount = _amountController.text.trim();
    final parsedAmount = Money.parse(enteredAmount);
    final amount = _items.isNotEmpty
        ? DebtItemCalculator.total(_items)
        : enteredAmount.isEmpty
        ? 0
        : parsedAmount;
    if (amount == null || !_hasValidDebtAmount) {
      setState(() => _amountTouched = true);
      return;
    }
    if (widget.merchantId == null &&
        _selectedMerchantId == null &&
        _nameController.text.trim().isEmpty) {
      return;
    }
    if (widget.ledgerType == LedgerType.receivable &&
        _phoneController.text.trim().isNotEmpty &&
        normalizePhoneNumber(_phoneController.text) == null) {
      setState(() {});
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('رقم الهاتف غير صالح')));
      return;
    }

    try {
      final merchantId = await _resolveMerchantId();
      if (merchantId == null) return;
      if (mounted) setState(() => _saving = true);
      if (widget.debtId == null) {
        final debt = await getIt<DebtRepository>().create(
          merchantId: merchantId,
          amount: amount,
          description: _descriptionController.text,
          transactionDate: _transactionDate,
          items: _items,
          ledgerType: widget.ledgerType,
        );
        unawaited(HapticFeedback.lightImpact());
        if (mounted) {
          context.pop<NewTransactionReference>(
            NewTransactionReference(id: debt.id, isDebt: true),
          );
        }
      } else {
        await getIt<DebtRepository>().update(
          id: widget.debtId!,
          amount: amount,
          description: _descriptionController.text,
          transactionDate: _transactionDate,
          items: _items,
          ledgerType: widget.ledgerType,
        );
        if (mounted) context.pop();
      }
    } catch (error, stackTrace) {
      debugPrint('Debt save failed: $error\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  bool get _hasPendingProductInput =>
      _productNameController.text.trim().isNotEmpty ||
      _unitPriceController.text.trim().isNotEmpty;

  bool get _hasValidDebtAmount {
    if (_items.isNotEmpty) {
      try {
        return DebtItemCalculator.total(_items) > 0;
      } on ArgumentError {
        return false;
      }
    }
    final amountText = _amountController.text.trim();
    final amount = Money.parse(amountText);
    if (amountText.isEmpty || amount == 0) {
      return _descriptionController.text.trim().isNotEmpty;
    }
    return amount != null && amount > 0;
  }

  String? _amountError(AppLocalizations l10n) {
    if (_items.isNotEmpty || !_amountTouched || _hasValidDebtAmount) {
      return null;
    }
    final amountText = _amountController.text.trim();
    final amount = Money.parse(amountText);
    if (amountText.isEmpty || amount == 0) {
      return l10n.amountOrDescriptionRequired;
    }
    return l10n.positiveAmountRequired;
  }

  bool get _isProductInputValid {
    final name = _productNameController.text.trim();
    final quantity = DebtItemCalculator.parseQuantityMilli(
      _quantityController.text,
    );
    final price = DebtItemCalculator.parseUnitPrice(_unitPriceController.text);
    if (name.isEmpty ||
        name.runes.length > 60 ||
        quantity == null ||
        price == null) {
      return false;
    }
    try {
      final items = [..._items];
      final editingIndex = _editingItemIndex;
      if (editingIndex != null) items.removeAt(editingIndex);
      DebtItemCalculator.total([
        ...items,
        DebtItemInput(name: name, quantityMilli: quantity, unitPrice: price),
      ]);
      return true;
    } on ArgumentError {
      return false;
    }
  }

  Future<void> _addOrUpdateProduct() async {
    if (!_isProductInputValid) return;
    final item = DebtItemInput(
      name: _productNameController.text.trim(),
      quantityMilli: DebtItemCalculator.parseQuantityMilli(
        _quantityController.text,
      )!,
      unitPrice: DebtItemCalculator.parseUnitPrice(_unitPriceController.text)!,
    );
    final editingIndex = _editingItemIndex;
    if (editingIndex == null &&
        _items.isEmpty &&
        widget.debtId != null &&
        !_originalDebtHadItems &&
        (_originalAmount ?? 0) > 0) {
      final l10n = AppLocalizations.of(context)!;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          content: Text(
            l10n.confirmReplaceDebtAmount(Money.format(item.lineTotal)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.confirm),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    setState(() {
      if (editingIndex == null) {
        _items = [..._items, item];
      } else {
        final updatedItems = [..._items];
        updatedItems[editingIndex] = item;
        _items = updatedItems;
      }
      _editingItemIndex = null;
      _showProductInputError = false;
      _amountController.text = '${DebtItemCalculator.total(_items)}';
      _productNameController.clear();
      _quantityController.text = '1';
      _unitPriceController.clear();
      _suggestions = const [];
    });
    _productNameFocus.requestFocus();
  }

  void _editProduct(int index) {
    final item = _items[index];
    setState(() {
      _editingItemIndex = index;
      _productNameController.text = item.name;
      _quantityController.text = DebtItemCalculator.formatQuantity(
        item.quantityMilli,
      );
      _unitPriceController.text = '${item.unitPrice}';
      _showProductInputError = false;
      _itemsExpanded = true;
    });
    _productNameFocus.requestFocus();
  }

  void _cancelProductEdit() {
    setState(() {
      _editingItemIndex = null;
      _productNameController.clear();
      _quantityController.text = '1';
      _unitPriceController.clear();
      _showProductInputError = false;
    });
  }

  void _removeProduct(int index) {
    setState(() {
      final updatedItems = [..._items]..removeAt(index);
      _items = updatedItems;
      _editingItemIndex = null;
      _productNameController.clear();
      _quantityController.text = '1';
      _unitPriceController.clear();
      _amountController.text = _items.isEmpty
          ? ''
          : '${DebtItemCalculator.total(_items)}';
      _showProductInputError = false;
    });
  }

  void _scheduleProductSuggestions() {
    _suggestionDebounce?.cancel();
    final request = ++_suggestionRequest;
    final query = _productNameController.text;
    if (query.trim().isEmpty) {
      if (mounted) setState(() => _suggestions = const []);
      return;
    }
    _suggestionDebounce = Timer(const Duration(milliseconds: 250), () async {
      try {
        final suggestions = await getIt<DebtRepository>().suggestItems(
          query: query,
          merchantId: widget.merchantId ?? _selectedMerchantId ?? 0,
          ledgerType: widget.ledgerType,
        );
        if (!mounted ||
            request != _suggestionRequest ||
            _productNameController.text != query) {
          return;
        }
        setState(() => _suggestions = suggestions);
      } catch (error, stackTrace) {
        debugPrint('Product suggestions failed: $error\n$stackTrace');
        if (mounted && request == _suggestionRequest) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.recordsLoadFailed),
            ),
          );
        }
      }
    });
  }

  void _selectSuggestion(DebtItemSuggestion suggestion) {
    setState(() {
      _productNameController.text = suggestion.name;
      _unitPriceController.text = '${suggestion.unitPrice}';
      _suggestions = const [];
    });
    _quantityFocus.requestFocus();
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final presentation = LedgerPresentation.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.debtId == null
              ? presentation.addDebtLabel(l10n, widget.ledgerType)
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
                          key: const Key('debt-merchant-name-field'),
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
                key: const Key('debt-amount-field'),
                controller: _amountController,
                enabled: _items.isEmpty,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.amount,
                  errorText: _amountError(l10n),
                  helperText: _items.isEmpty ? null : l10n.itemsAmountHelper,
                  prefixIcon: const Icon(Icons.payments_outlined),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: Text(l10n.productDetailsOptional),
                  trailing: Icon(
                    _itemsExpanded ? Icons.expand_less : Icons.expand_more,
                  ),
                  onTap: () => setState(() => _itemsExpanded = !_itemsExpanded),
                ),
                AnimatedSize(
                  duration: AppMotion.duration(
                    context,
                    AppMotion.switchDuration,
                  ),
                  curve: AppMotion.curve,
                  child: _itemsExpanded
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_items.isNotEmpty) ...[
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    for (
                                      var index = 0;
                                      index < _items.length;
                                      index++
                                    )
                                      ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxWidth:
                                              MediaQuery.sizeOf(context).width -
                                              72,
                                        ),
                                        child: InputChip(
                                          key: Key('debt-item-chip-$index'),
                                          materialTapTargetSize:
                                              MaterialTapTargetSize.padded,
                                          label: Text(
                                            '${_items[index].name} x '
                                            '${DebtItemCalculator.formatQuantity(_items[index].quantityMilli)} · '
                                            '${Money.format(_items[index].lineTotal)}',
                                            softWrap: true,
                                          ),
                                          onPressed: () => _editProduct(index),
                                          onDeleted: () =>
                                              _removeProduct(index),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                              ],
                              TextField(
                                key: const Key('debt-item-name-field'),
                                controller: _productNameController,
                                focusNode: _productNameFocus,
                                textInputAction: TextInputAction.next,
                                onChanged: (_) => setState(() {}),
                                onSubmitted: (_) =>
                                    _quantityFocus.requestFocus(),
                                decoration: InputDecoration(
                                  labelText: l10n.productName,
                                ),
                              ),
                              if (_suggestions.isNotEmpty)
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxHeight: 220,
                                  ),
                                  child: Card(
                                    margin: EdgeInsets.zero,
                                    child: ListView.builder(
                                      shrinkWrap: true,
                                      itemCount: _suggestions.length,
                                      itemBuilder: (context, index) {
                                        final suggestion = _suggestions[index];
                                        return ListTile(
                                          dense: true,
                                          title: Text(suggestion.name),
                                          subtitle: Text(
                                            Money.format(suggestion.unitPrice),
                                          ),
                                          onTap: () =>
                                              _selectSuggestion(suggestion),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      key: const Key(
                                        'debt-item-quantity-field',
                                      ),
                                      controller: _quantityController,
                                      focusNode: _quantityFocus,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      textInputAction: TextInputAction.next,
                                      onChanged: (_) => setState(() {}),
                                      onSubmitted: (_) =>
                                          _unitPriceFocus.requestFocus(),
                                      decoration: InputDecoration(
                                        labelText: l10n.quantity,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      key: const Key(
                                        'debt-item-unit-price-field',
                                      ),
                                      controller: _unitPriceController,
                                      focusNode: _unitPriceFocus,
                                      keyboardType: TextInputType.number,
                                      textInputAction: TextInputAction.done,
                                      onChanged: (_) => setState(() {}),
                                      onSubmitted: (_) {
                                        if (_isProductInputValid) {
                                          _addOrUpdateProduct();
                                        }
                                      },
                                      decoration: InputDecoration(
                                        labelText: l10n.unitPrice,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (_isProductInputValid) ...[
                                const SizedBox(height: 8),
                                Text(
                                  '${l10n.lineTotal}: '
                                  '${Money.format(DebtItemCalculator.lineTotal(DebtItemCalculator.parseQuantityMilli(_quantityController.text)!, DebtItemCalculator.parseUnitPrice(_unitPriceController.text)!))}',
                                  textAlign: TextAlign.end,
                                ),
                              ],
                              if (_showProductInputError) ...[
                                const SizedBox(height: 4),
                                Text(
                                  l10n.pendingProductFields,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Wrap(
                                alignment: WrapAlignment.end,
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (_editingItemIndex != null)
                                    TextButton(
                                      onPressed: _cancelProductEdit,
                                      child: Text(l10n.cancelProductEdit),
                                    ),
                                  FilledButton(
                                    key: const Key('debt-item-add-button'),
                                    onPressed: _isProductInputValid
                                        ? _addOrUpdateProduct
                                        : null,
                                    child: Text(
                                      _editingItemIndex == null
                                          ? l10n.addProduct
                                          : l10n.updateProduct,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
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
                      key: const Key('debt-description-field'),
                      controller: _descriptionController,
                      onChanged: (_) => setState(() {}),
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
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('debt-form-submit-button'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed:
                _saving ||
                    (!_hasValidDebtAmount && !_hasPendingProductInput) ||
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
              widget.debtId == null
                  ? presentation.addDebtLabel(l10n, widget.ledgerType)
                  : l10n.save,
            ),
          ),
        ],
      ),
    );
  }
}
