import 'package:flutter/material.dart';

import '../../core/domain/ledger_type.dart';
import '../localization/app_localizations.dart';

class LedgerPresentation extends ThemeExtension<LedgerPresentation> {
  const LedgerPresentation({
    required this.payablePrimary,
    required this.payablePrimaryText,
    required this.receivablePrimary,
    required this.receivablePrimaryText,
    required this.receivableNeutral,
    required this.receivableNeutralText,
  });

  final Color payablePrimary;
  final Color payablePrimaryText;
  final Color receivablePrimary;
  final Color receivablePrimaryText;
  final Color receivableNeutral;
  final Color receivableNeutralText;

  static LedgerPresentation of(BuildContext context) =>
      Theme.of(context).extension<LedgerPresentation>() ??
      LedgerPresentation.defaults(Theme.of(context).brightness);

  static LedgerPresentation defaults(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const LedgerPresentation(
        payablePrimary: Color(0xFFB71C1C),
        payablePrimaryText: Color(0xFFFFFFFF),
        receivablePrimary: Color(0xFFFFB300),
        receivablePrimaryText: Color(0xFF211400),
        receivableNeutral: Color(0xFF64B5F6),
        receivableNeutralText: Color(0xFF08131C),
      );
    }
    return const LedgerPresentation(
      payablePrimary: Color(0xFFC62828),
      payablePrimaryText: Color(0xFFFFFFFF),
      receivablePrimary: Color(0xFFFFC107),
      receivablePrimaryText: Color(0xFF211400),
      receivableNeutral: Color(0xFF1565C0),
      receivableNeutralText: Color(0xFFFFFFFF),
    );
  }

  Color primary(LedgerType ledger) =>
      ledger == LedgerType.payable ? payablePrimary : receivablePrimary;

  Color onPrimary(LedgerType ledger) =>
      ledger == LedgerType.payable ? payablePrimaryText : receivablePrimaryText;

  String tabLabel(AppLocalizations l10n, LedgerType ledger) =>
      ledger == LedgerType.payable ? l10n.merchants : l10n.customers;

  String listTitle(AppLocalizations l10n, LedgerType ledger) =>
      ledger == LedgerType.payable ? l10n.merchants : l10n.customers;

  String addDebtLabel(AppLocalizations l10n, LedgerType ledger) =>
      ledger == LedgerType.payable ? l10n.addDebt : l10n.addCreditSale;

  String addPaymentLabel(AppLocalizations l10n, LedgerType ledger) =>
      ledger == LedgerType.payable ? l10n.addPayment : l10n.addCollection;

  String debtTypeLabel(AppLocalizations l10n, LedgerType ledger) =>
      ledger == LedgerType.payable ? l10n.debtType : l10n.creditSaleType;

  String paymentTypeLabel(AppLocalizations l10n, LedgerType ledger) =>
      ledger == LedgerType.payable ? l10n.paymentType : l10n.collectionType;

  String topSectionLabel(AppLocalizations l10n, LedgerType ledger) =>
      ledger == LedgerType.payable
      ? l10n.mostIndebted
      : l10n.mostIndebtedCustomers;

  String settledLabel(AppLocalizations l10n, LedgerType ledger) =>
      ledger == LedgerType.payable
      ? l10n.settledPayable
      : l10n.settledReceivable;

  @override
  LedgerPresentation copyWith({
    Color? payablePrimary,
    Color? payablePrimaryText,
    Color? receivablePrimary,
    Color? receivablePrimaryText,
    Color? receivableNeutral,
    Color? receivableNeutralText,
  }) => LedgerPresentation(
    payablePrimary: payablePrimary ?? this.payablePrimary,
    payablePrimaryText: payablePrimaryText ?? this.payablePrimaryText,
    receivablePrimary: receivablePrimary ?? this.receivablePrimary,
    receivablePrimaryText: receivablePrimaryText ?? this.receivablePrimaryText,
    receivableNeutral: receivableNeutral ?? this.receivableNeutral,
    receivableNeutralText: receivableNeutralText ?? this.receivableNeutralText,
  );

  @override
  ThemeExtension<LedgerPresentation> lerp(
    covariant ThemeExtension<LedgerPresentation>? other,
    double t,
  ) => this;
}
