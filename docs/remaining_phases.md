# Daftari remaining implementation phases

These phases cover only undone work from previous audits and requests. They
do not start additional features beyond the stated scopes.

## Remaining Phase A - Stabilization and compile verification

- Resolve current localization getter inconsistencies.
- Resolve NavigationBar/router and settings/settings-start-tab compile issues.
- Resolve StatsRepository/StatsScreen API, import, and model issues.
- Run formatting, `flutter analyze`, and targeted tests.
- Separate genuine baseline failures from regressions.

## Remaining Phase B - Phase 1 data completion

- Finish real Drift v7-to-v8 migration verification from dumped schemas and
  populated old data.
- Finish explicit same-name cross-ledger merchant tests.
- Finish ledger isolation tests for totals, balances, top lists, recent
  transactions, search, suggestions, settlement, and archive.
- Finish merchant/debt/payment/add/merge/archive mismatch typed-error tests.
- Verify backup old/new/unsupported behavior and leave current data untouched
  on unsupported restores.

## Remaining Phase C - Phase 2 presentation completion

- Complete ledger-specific wording/icons/colors in forms, dialogs, archive,
  merchant page, details, filters, empty states, snackbars, and PDF/statement
  labels.
- Remove silent payable fallbacks from detail-entry screens; derive ledger
  from merchant/transaction or show an error state.
- Replace tab-entry payable defaults only where allowed.
- Add shared both-ledger RTL/LTR 1.5x widget coverage for all requested
  screens and dialogs.
- Fix or list the 13 pre-existing `test/widget_test.dart` failures.

## Remaining Phase D - Phase 3 navigation completion

- Verify StatefulShellRoute state/scroll preservation and shell bar behavior.
- Verify back behavior from customers to merchants and app exit.
- Verify start-tab settings, last-used behavior, and onboarding choice.
- Verify onboarding and app-lock flows, including shell bypass for detail/settings/archive.
- Add and run navigation and lock tests.

## Remaining Phase E - Phase 4 customer features

- Finish customer phone create/edit/page UI, validation, and storage.
- Implement customer sort chips and latest-active-collection repository queries.
- Complete ledger-aware statement periods, opening balance, running balance,
  totals, fonts, large-list performance, and safe temporary files.
- Complete customer-page WhatsApp statement and reminder actions, period reuse,
  prefilled messages, one-time dialog, phone enabled states, and system-share
  fallback.
- Finish Android package detection/preferred-package direct share integration
  and dedicated share-folder cleanup.
- Add mocked-channel, normalization, statement arithmetic, archive, and
  performance tests.
- Document unofficial jid behavior and manual WhatsApp/WhatsApp Business tests.

## Remaining Phase F - Phase 5 stats completion

- Localize all stats strings and labels.
- Complete repository tests for position figures, month boundaries, 6-month
  values, top lists, overdue customers, active-only records, and no ledger
  mixing.
- Scale 6-month bar widgets by value and provide useful labels.
- Complete EmptyState and no-data behavior for every stats section.
- Verify tappable top lists and overdue rows navigate correctly.

## Execution order

1. Stabilization and compile verification.
2. Phase 3 navigation completion.
3. Phase 2 presentation completion.
4. Phase 1 data completion.
5. Phase 4 customer features.
6. Phase 5 stats completion.

This order is a suggested dependency order: stabilization comes first,
navigation/presentation depend on stable routing/localization, data tests should
be stable before customer work, and customer statement/share work precedes the
final stats integration checks.
