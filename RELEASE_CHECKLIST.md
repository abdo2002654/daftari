# Daftari Release Checklist

## Privacy Policy

Suggested privacy-policy text:

> Daftari is an offline personal account-management application. The app does
> not require an account and does not collect, transmit, sell, or share personal
> or financial data. Debts, payments, merchant records, receipt images, settings,
> backups, and PIN credentials remain on the user's device. A user may explicitly
> share a PDF statement or backup using the device operating system. Hosting or
> processing performed by a third-party app selected by the user is outside the
> app. Android Auto Backup is disabled for Daftari.

Host this text at a public URL before Play Store submission.

## Google Play Data Safety

- User data collection: **No**
- Server or third-party transmission: **No**
- Accounts: **No**
- Analytics or advertising SDKs: **No**
- Local financial data: stored on-device
- Data sharing: only when the user explicitly uses Android sharing
- Encrypted in transit: not applicable because the app makes no network requests
- Data deletion: users can delete records locally; uninstalling removes app data
- Security practices: local SQLite, receipt image storage, recovery backup,
  salted PIN hash, and Android secure-window protection

Confirm answers in Play Console against the exact final dependency and manifest.

## Android Permissions

- `CAMERA`: capture payment receipts.
- `READ_MEDIA_IMAGES`: select payment receipts from the gallery on supported
  Android versions.
- No location, contacts, microphone, phone, SMS, storage-wide, analytics,
  network, account, or background-sync permissions are required.
- Remove any permission or plugin declaration that is not used in the final build.

## Signed Release Build

1. Create an upload keystore outside the source repository.
2. Store keystore passwords and aliases in the local environment or an approved
   secret manager; never commit them.
3. Configure signing in `android/key.properties` or Gradle environment variables.
4. Use a unique, monotonically increasing `versionCode` and a matching
   `versionName` for each release.
5. Run:

   ```powershell
   flutter clean
   flutter pub get
   flutter gen-l10n
   flutter test
   flutter analyze --no-fatal-infos
   flutter build appbundle --release
   ```

6. Upload `build/app/outputs/bundle/release/app-release.aab` to Play Console.
7. Verify keystore ownership, signing certificate, package name, target API level,
   release target, and Android App Bundle output before submission.

This checklist does not claim that a signed AAB has been created or uploaded.

## Closed Testing

Play policy may require a closed test of at least 12 testers for 14 continuous
days for a new personal Google Play account. Before release:

- Recruit at least 12 eligible testers with stable Android devices.
- Ask testers to join the official Play closed-test link using the required Google
  account enrollment method.
- Keep the test active for at least 14 continuous days.
- Define a test window and record device, Android version, locale, and outcome.
- Track crash reports, restore failures, image failures, lock behavior, and UI
  overflow findings.
- Do not present closed testing as complete until Google reports the tester
  requirement as satisfied.

## Current Policy and Developer Verification

Before submission, manually verify the current Google Play Console requirements:

- Android Developer Verification requirements and account identity steps.
- Personal versus organization developer account rules.
- Closed testing eligibility and 12-tester/14-day requirements.
- Target API level and Play policy requirements.
- Data safety declarations.
- Privacy policy URL and app store listing requirements.
- Permissions declarations and machine-readable policy compliance.
- Distribution restrictions for local authentication and secure storage.

## Manual QA

- Test low-end Android devices with limited memory.
- Test Android 8 and newer supported versions if available.
- Test narrow screens (approximately 320–360 px wide).
- Test large font scales and 200% display scaling.
- Test Arabic RTL and English LTR layouts.
- Test light and dark themes.
- Add, edit, and delete debts and payments.
- Verify balances and timeline date ordering.
- Test merchant rename and merge rollback.
- Test backup and restore with corrupt, wrong-schema, and interrupted inputs.
- Test missing and oversized receipt images.
- Test PDF statements with long names, long lists, and 15-digit amounts.
- Test app lock at immediate, 30-second, and 5-minute delays.
- Test biometric success, failure, unavailable hardware, and PIN fallback.
- Verify app content is hidden from recent apps when the Android lock is enabled.
- Verify no network calls or cloud services occur.
