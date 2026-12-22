# Daftari | دفتري

Daftari is an offline-first Flutter mobile application for recording personal
merchant debts and payments.

## Requirements

- Flutter 3.50 or compatible
- Dart 3.14 or compatible
- Android SDK for Android builds

## Run

```powershell
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
flutter run
```

## Test

```powershell
flutter test
flutter analyze --no-fatal-infos
```

## Architecture

- Feature-first layout under `lib/features`
- Drift/SQLite local database
- BLoC/Cubit state management
- Repositories isolate UI from data access
- Integer values for all financial amounts
- GoRouter navigation
- Flutter localization for Arabic and English

## Data Safety

The app never stores the final balance. Balances are calculated from debt and
payment records. Merchant deletion is blocked while financial records exist.
Manual backups include the SQLite database, receipt images, and a manifest.
Backups are created from **Settings > Backup** and shared as a local ZIP file.
To restore data, use **Settings > Restore** and select the backup ZIP.
The app verifies the archive and staged database before replacing local data.

Merchant account statements can be shared as RTL Arabic PDFs from the merchant
details screen. PDF generation is offline and embeds Cairo Bold for Arabic text
and Google Sans for English text.

An optional app lock uses a 4–6 digit PIN and optional device biometrics. The
PIN is stored only as a salted SHA-256 hash. Android enables secure-window
protection while the lock is active to hide app content in recent apps.

Receipt images are resized to a maximum 1600-pixel dimension and JPEG-compressed
before local storage. Debt and payment schema entries include an internal SDG
currency field; no multi-currency UI is exposed.
