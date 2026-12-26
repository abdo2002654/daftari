# Ledger presentation audit

Scope: `lib/` excluding generated files and localization resource files themselves. This is read-only audit output.

## A. Ledger-specific wording/icons/colors

### forms

| File | Line | Key/text/icon/color | Receivable equivalent in LedgerPresentation |
|---|---:|---|---|
| `features/debts/presentation/debt_form_screen.dart` | 441 | `l10n.addDebt` | `addCreditSale` / “بيع بالآجل” |
| `features/debts/presentation/debt_form_screen.dart` | 511 | `Icons.payments_outlined` (amount/payment affordance) | Ledger-specific debt/sale icon from presentation (not yet defined) |
| `features/payments/presentation/payment_form_screen.dart` | 216 | `l10n.addPayment` | `addCollection` / “تحصيل جديد” |
| `features/payments/presentation/payment_form_screen.dart` | 288 | `Icons.payments_outlined` | Ledger-specific payment/collection icon from presentation (not yet defined) |
| `features/payments/presentation/payment_form_screen.dart` | 337 | `Icons.receipt_long_outlined` | Ledger-neutral? Receipt/collection attachment is neutral unless wording is collection-specific. |

### dialogs

| File | Line | Key/text/icon/color | Receivable equivalent |
|---|---:|---|---|
| `features/transactions/presentation/transaction_detail_screen.dart` | 404-405 | `deleteDebtConfirm` / `deletePaymentConfirm` | Credit-sale/collection delete wording in presentation/localization |
| `features/merchants/presentation/merchant_detail_screen.dart` | 454 | `l10n.archiveSettledTitle` | “Archive settled account” equivalent for receivable/sPaid |
| `features/merchants/presentation/merchant_detail_screen.dart` | 459 | `l10n.debtsToArchive` | Credit sales to archive |
| `features/merchants/presentation/merchant_detail_screen.dart` | 460 | `l10n.paymentsToArchive` | Collections to archive |
| `features/merchants/presentation/merchant_detail_screen.dart` | 677 | `l10n.settled` | `settledReceivable` / “تم السداد” |
| `features/merchants/presentation/merchant_detail_screen.dart` | 688 | `l10n.debtsToMove` | Credit sales to move |
| `features/merchants/presentation/merchant_detail_screen.dart` | 689 | `l10n.paymentsToMove` | Collections to move |
| `features/merchants/presentation/merchant_detail_screen.dart` | 763 | delete debt/payment confirm | Credit-sale/collection delete wording |
| `features/merchants/presentation/merchant_detail_screen.dart` | 765 | debt/payment type label | Credit sale/collection via LedgerPresentation |
| Rename/merge dialogs: ledger-neutral in file except merchant naming; still require ledger-aware confirmation copy from presentation. | — | `mergeConfirmation`, `deleteConfirmation`, `rename` copy | Customer vs merchant wording |

### archive

| File | Line | Key/text/icon/color | Receivable equivalent |
|---|---:|---|---|
| `features/archive/presentation/archive_screen.dart` | 173 | `archiveSettledTotal` | Receivable settled/paid total wording |
| `features/archive/presentation/archive_screen.dart` | 86,160 | archive icon | Ledger neutral (same operation) |
| `features/archive/presentation/archive_batch_screen.dart` | 278 | `debtsToArchive` | Credit sales |
| `features/archive/presentation/archive_batch_screen.dart` | 279 | `paymentsToArchive` | Collections |
| `features/archive/presentation/archive_batch_screen.dart` | 281 | `archiveSettledTotal` | Receivable paid/settled total |
| `features/archive/presentation/archive_batch_screen.dart` | 278-281 | batch summary | LedgerPresentation/ledger-specific summary |

### merchant page

| File | Line | Key/text/icon/color | Receivable equivalent |
|---|---:|---|---|
| `features/merchants/presentation/merchant_detail_screen.dart` | 157 | `l10n.settled` | `settledReceivable` |
| 222 | `l10n.addDebt` | `addCreditSale` |
| 251 | `l10n.addPayment` | `addCollection` |
| `merchant_transaction_card.dart` | 49-60,184-210 | transaction/debt/payment colors/icons and action backgrounds | LedgerPresentation primary/neutral/collection colors; sale amber, collection green |
| `merchant_transaction_card.dart` | 92 | `debtType/paymentType` | `creditSaleType/collectionType` |
| `merchant_transaction_card.dart` | 85-86 | arrow_downward/arrow_upward | Ledger-specific transaction direction icon from presentation (not yet centralized) |
| `merchant_detail_screen.dart` | 135-163,211-241,312 | owed/debt/payment/amber/red/green colors | LedgerPresentation payable/receivable tokens |
| `merchant_detail_screen.dart` | 438+ uses and colors | ledger-specific repository calls and summaries | Already requires widget ledger in many places, presentation copy still incomplete |

### details

| File | Line | Key/text/icon/color | Receivable equivalent |
|---|---:|---|---|
| `features/transactions/presentation/transaction_detail_screen.dart` | 404-405 | delete debt/payment confirmations | credit-sale/collection confirmations |
| `features/transactions/presentation/transaction_detail_screen.dart` | 242-248 | arrow icon and debt/payment type label | Credit sale/collection; sale amber, collection green |
| `features/transactions/presentation/transaction_detail_screen.dart` | 198-199 | transaction green colors | Collection green / presentation token |
| `features/transactions/data/transaction_pdf_builder.dart` | 95 | debt/payment type key | Credit sale/collection |

### filters

| File | Line | Key/text/icon/color | Receivable equivalent |
|---|---:|---|---|
| `features/merchants/presentation/merchant_balances_screen.dart` | 83 | debts or owedToYou title | Customer receivable totals/list title |
| 87,105 | payments/receipt/account_balance icons | Collections/customer advance affordances |
| `features/payments/presentation/payments_history_screen.dart` | 69 | `l10n.payments` | `totalCollections` / collections history |
| `features/dashboard/presentation/dashboard_screen.dart` | 205,219 | total debts/total payments | `totalCreditSales/totalCollections` |
| 369 | most indebted | `mostIndebtedCustomers` |
| 317,346 | add debt/payment | credit sale/collection |

### empty states

| File | Line | Key/text/icon/color | Receivable equivalent |
|---|---:|---|---|
| `features/merchants/presentation/merchants_screen.dart` | 129 | `l10n.settled` | `settledReceivable` |
| `features/merchants/presentation/merchants_screen.dart` | 108-109 | balance amber/due color | Receivable amber/neutral presentation token |
| `features/merchants/presentation/merchants_screen.dart` | 133-134 | green/teal balance colors | LedgerPresentation settled/advance tokens |
| Dashboard/merchants empty-state localization keys not yet ledger parameterized | — | Merchant/no merchants/no transactions/debt/payment empties | Customer/no customers/no transactions/credit-sale/collection empties |

### snackbars

| File | Line | Key/text/icon/color | Receivable equivalent |
|---|---:|---|---|
| `merchant_detail_screen.dart` settlement/archive/restore/delete snackbars | various | debt/payment/archive/settled wording | credit-sale/collection/paid wording |
| `transaction_detail_screen.dart` delete failed snackbar | 427-ish | transaction delete neutral? | Keep ledger-neutral if no debt/payment wording |

### other

| File | Line | Key/text/icon/color | Receivable equivalent |
|---|---:|---|---|
| `features/dashboard/presentation/dashboard_screen.dart` | 205-369 | totals/actions/top/merchant count | LedgerPresentation and receivable localization |
| `features/merchants/presentation/merchant_balances_screen.dart` | 83-105,132 | payable due/credit labels/colors | Receivable due/customer advance/neutral presentation |
| `features/merchants/data/statement_export_service.dart` | 36-38 | “المتبقي عليك” / “رصيد لصالحك” | “المستحق لك” / “رصيد للعميل” |
| `features/merchants/data/statement_export_service.dart` | 91-92 | “دين” / “تحويلة” | “بيع بالآجل” / “تحصيل” |
| `features/dashboard/presentation/dashboard_screen.dart` | 210-225,308-338,448-529 | payable debt/payment/red/green/yellow colors | LedgerPresentation payable/receivable tokens |
| `features/merchants/presentation/merchants_screen.dart` | 108-134 | balance yellow/green/teal | Receivable amber/green/blue presentation tokens |
| `features/payments/presentation/payments_history_screen.dart` | 69,95,175 | payments title/receipt icon/green | Collections title/icon/green collection token |

## B. Uses of `LedgerType.payable` outside tab entry points and tests

| File | Line(s) | Tab entry point? | Derivable from merchant? |
|---|---:|---|---|
| `features/debts/presentation/debt_form_screen.dart` | 26 | Constructor default; not necessarily tab entry | Yes if opened for merchant/debt; no for add tab until tab supplies ledger |
| `features/payments/presentation/payment_form_screen.dart` | 27 | Constructor default; not necessarily tab entry | Yes if opened for merchant/payment; no for add tab until tab supplies ledger |
| `features/settings/presentation/settings_screen.dart` | 40 | No | Archive list/batches must derive/filter ledger; settings likely cross-ledger? |
| `features/payments/presentation/payments_history_screen.dart` | 33-34 | No (history screen) | Tab ledger parameter should be required; no merchant single derivation |
| `features/archive/presentation/archive_screen.dart` | 26,33 | Possibly archive tab/filter entry | Ledger filter is tab parameter or all; batches derive merchant |
| `features/archive/presentation/archive_batch_screen.dart` | 34,168 | No | Yes, batch has merchant_id then merchant.ledgerType |
| `features/archive/data/archive_service.dart` | 36,43 | No | Batch merchant derive ledger |
| `features/merchants/presentation/merchant_detail_screen.dart` | 438,487,516,574,595,670,715,787,792,798,830 | No | Yes, `widget.ledgerType`/merchant record should be used (after remaining cleanup) |
| `features/merchants/presentation/merchant_balances_screen.dart` | 36-38 | Dashboard/tab summary entry | Ledger tab parameter required; no single merchant derivation |
| `features/dashboard/presentation/dashboard_screen.dart` | 26 | Tab entry allowed | Tab parameter |
| `features/merchants/presentation/merchants_screen.dart` | 18 | Tab entry allowed | Tab parameter |
| `app/presentation/ledger_presentation.dart` | many | Helper, not entry | Not a default; expected payable branches |
| `core/domain/ledger_type.dart` | 10 | Parsing fallback | Could hide unknown ledger; audit/repository fallback should be considered |

## C. Screens/dialogs lacking both-ledger widget tests

- Dashboard
- Merchants list
- Merchant page with transactions
- Add/edit debt form
- Add/edit payment form
- Transaction details (only limited payable/receivable label test, not shared RTL/LTR/1.5x matrix)
- Archive list
- Archive batch details
- Delete dialog
- Archive settlement dialog
- Merge dialog
- Rename dialog
- Empty states

## Batch plan (at most 5 files per batch)

1. `features/debts/presentation/debt_form_screen.dart`, `features/payments/presentation/payment_form_screen.dart`, `features/merchants/presentation/merchant_detail_screen.dart`, `features/transactions/presentation/transaction_detail_screen.dart`, `features/merchants/presentation/merchant_transaction_card.dart`
2. Rename/merge/delete/archive dialogs in `merchant_detail_screen.dart`, `transactions/transaction_detail_screen.dart`, `merchants/presentation/rename_merchant_dialog.dart`, `archive/presentation/archive_screen.dart`, `archive/presentation/archive_batch_screen.dart`
3. Archive parameterization: `archive/presentation/archive_screen.dart`, `archive/presentation/archive_batch_screen.dart`, `archive/data/archive_service.dart`, `archive/data/archive_repository.dart`, `settings/presentation/settings_screen.dart`
4. Empty states/snackbars: `dashboard/presentation/dashboard_screen.dart`, `merchants/presentation/merchants_screen.dart`, `merchant_detail_screen.dart`, `transaction_detail_screen.dart`, `core/widgets/empty_state.dart`
5. Filters/summaries/exports: `merchant_balances_screen.dart`, `payments_history_screen.dart`, `dashboard_screen.dart`, `merchants/data/statement_export_service.dart`, `transactions/data/transaction_pdf_builder.dart`
6. Shared test helper plus requested matrix: `test/ledger_presentation_widget_test.dart`, `test/features/debt_form_items_test.dart`, `test/features/archive_widget_test.dart`, `test/features/transaction_detail_screen_test.dart`, `test/widget_test.dart`
