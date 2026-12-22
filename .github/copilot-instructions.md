# Daftari Copilot Instructions

Follow the complete project specification in
[`DAFTARI_COPILOT_PROJECT_GUIDE.md`](../DAFTARI_COPILOT_PROJECT_GUIDE.md).
These short rules are enforceable defaults; the user’s current task takes
precedence where it explicitly differs.

- Keep the app fully offline. Do not add accounts, network calls, analytics,
  cloud sync, or backend services.
- Money is integer-only. A debt is money the user owes the merchant; a
  payment reduces it. Balance is always derived: debts minus payments.
- Never store a computed balance or use floating-point amounts.
- Never silently alter or delete a debt or payment as a side effect.
- `created_at` is immutable entry time. `transaction_date` is the editable
  event date and cannot be in the future.
- `normalized_name` is for matching and suggestions only, never uniqueness;
  never auto-merge merchants.
- Reassign records only through a user-confirmed merchant merge, preceded by
  a local backup and performed transactionally.
- Validate positive integer amounts in both the UI and repository. Preserve
  existing records, including legacy zero-amount entries.
- Store receipt paths as relative filenames and resolve them under app
  documents at runtime.
- All schema changes require versioned, data-preserving migrations and tests
  that migrate populated old databases.
- Put business logic in repositories/services, not screens or widgets.
- All user-facing text belongs in localization resources and must support
  Arabic RTL and English LTR.
- Keep changes surgical, follow existing architecture, and update directly
  related documentation.
- Run formatting, targeted tests, and `flutter analyze` for code changes;
  report any validation that could not be completed.
