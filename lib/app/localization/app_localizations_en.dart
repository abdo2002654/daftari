// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Daftari';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get stats => 'Statistics';

  @override
  String get statsComingSoon => 'Statistics coming soon';

  @override
  String get startTab => 'Opening tab';

  @override
  String get startTabMerchants => 'Merchants';

  @override
  String get startTabCustomers => 'Customers';

  @override
  String get startTabLastUsed => 'Last used tab';

  @override
  String get onboardingChoiceTitle => 'Choose how to use Daftari';

  @override
  String get onboardingChoiceDescription => 'Choose what you want to manage';

  @override
  String get onboardingChoiceMerchants => 'Merchants';

  @override
  String get onboardingChoiceCustomers => 'Customers';

  @override
  String get onboardingChoiceBoth => 'Merchants and customers';

  @override
  String get merchants => 'Merchants';

  @override
  String get customers => 'Customers';

  @override
  String get addCreditSale => 'Add credit sale';

  @override
  String get addCollection => 'Add collection';

  @override
  String get creditSaleType => 'Credit sale';

  @override
  String get collectionType => 'Collection';

  @override
  String get mostIndebtedCustomers => 'Most indebted customers';

  @override
  String get settledPayable => 'Settled payable';

  @override
  String get settledReceivable => 'Settled receivable';

  @override
  String get receivableEmptyMerchants => 'No customers';

  @override
  String get receivableEmptyTransactions => 'No transactions';

  @override
  String get creditSaleFormTitle => 'Add credit sale';

  @override
  String get collectionFormTitle => 'Add collection';

  @override
  String get archiveConfirmation => 'Archive this item?';

  @override
  String get deleteConfirmation => 'Delete this item?';

  @override
  String get mergeConfirmation => 'Merge merchants?';

  @override
  String get receivableOwedToMe => 'Owed to me';

  @override
  String get receivableCustomerAdvance => 'Customer advance';

  @override
  String get noReceivables => 'No receivables';

  @override
  String get totalCreditSales => 'Total credit sales';

  @override
  String get totalCollections => 'Total collections';

  @override
  String get settings => 'Settings';

  @override
  String get debts => 'Debts';

  @override
  String get payments => 'Payments';

  @override
  String get addDebt => 'Add debt';

  @override
  String get addPayment => 'Add payment';

  @override
  String get merchantName => 'Merchant name';

  @override
  String get amount => 'Amount';

  @override
  String get description => 'Description';

  @override
  String get save => 'Save';

  @override
  String get positiveAmountRequired => 'Enter an amount greater than zero';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get language => 'Language';

  @override
  String get storeName => 'Store name';

  @override
  String get theme => 'Theme';

  @override
  String get systemTheme => 'system';

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get netBalance => 'Net balance';

  @override
  String get merchantCount => 'Merchants';

  @override
  String get recentOperations => 'Recent operations';

  @override
  String get noMerchants => 'no merchants created yet';

  @override
  String get noOperations => 'No operations yet';

  @override
  String get merchantDetails => 'Merchant details';

  @override
  String get due => 'Due';

  @override
  String get settled => 'Settled';

  @override
  String get credit => 'Credit balance';

  @override
  String get totalDebts => 'Total debts';

  @override
  String get owedToYou => 'Owed to you';

  @override
  String get totalPayments => 'Total payments';

  @override
  String get currentBalance => 'Current balance';

  @override
  String balanceAfterTransaction(Object balance) {
    return 'Balance after transaction: $balance';
  }

  @override
  String get timeline => 'Operations';

  @override
  String get delete => 'Delete';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get noOwedMerchants => 'No merchants currently owe you';

  @override
  String get deleteDebtConfirm => 'Delete this debt?';

  @override
  String get deletePaymentConfirm => 'Delete this payment?';

  @override
  String get deleteMerchantConfirm => 'Delete this merchant?';

  @override
  String get merchantHasRecords =>
      'This merchant cannot be deleted because it has debts, payments, or archived accounts';

  @override
  String get search => 'Search';

  @override
  String get backup => 'Backup';

  @override
  String get restore => 'Restore backup';

  @override
  String get appInfo => 'App information';

  @override
  String get version => 'Version';

  @override
  String get imageSoon =>
      'Receipt image management will be added in the next phase';

  @override
  String get edit => 'Edit';

  @override
  String get fromGallery => 'From gallery';

  @override
  String get fromCamera => 'Take photo';

  @override
  String get removeReceipt => 'Remove receipt';

  @override
  String get viewReceipt => 'View receipt';

  @override
  String get backupFailed => 'Could not create backup';

  @override
  String get backupSuccess => 'Backup created successfully';

  @override
  String get backupReminder =>
      'You have not created a backup in more than 7 days';

  @override
  String get backupNow => 'Back up now';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get restoreFailed =>
      'Restore failed; your previous data was preserved';

  @override
  String get restoreInvalid => 'The backup file is corrupt or invalid';

  @override
  String get restoreUnsupported =>
      'This backup database version is not supported';

  @override
  String get restoreRecoveryRequired =>
      'Safe restore could not finish. Reopen the app to recover your previous data.';

  @override
  String get restoreSuccess => 'Backup restored successfully';

  @override
  String get dashboardLoadFailed => 'Could not load dashboard data';

  @override
  String get retry => 'Retry';

  @override
  String get transactionDetails => 'Transaction details';

  @override
  String get debtType => 'Debt';

  @override
  String get paymentType => 'Payment';

  @override
  String get date => 'Date';

  @override
  String get transactionDate => 'Transaction date';

  @override
  String get transactionLoadFailed => 'Could not load transaction details';

  @override
  String get transactionDeleteFailed => 'Could not delete the transaction';

  @override
  String get receiptCleanupFailed =>
      'The transaction was deleted, but its receipt could not be removed';

  @override
  String get transactionNotFound => 'Transaction not found';

  @override
  String get recordsLoadFailed => 'Could not load records';

  @override
  String get noOutstandingDebts => 'No outstanding debts';

  @override
  String get noPayments => 'No payments yet';

  @override
  String get addReceipt => 'Add receipt';

  @override
  String get matchingMerchantQuestion =>
      'Use the existing merchant or create a new merchant?';

  @override
  String get createNewMerchant => 'Create new merchant';

  @override
  String get saveFailed => 'Could not save the transaction';

  @override
  String get renameMerchant => 'Rename merchant';

  @override
  String get merchantNameRequired => 'Enter a merchant name';

  @override
  String get renameDuplicateWarning =>
      'Another merchant has the same name. Continue anyway?';

  @override
  String get mergeMerchantIntoThis => 'Merge another merchant into this one';

  @override
  String get searchMerchants => 'Search merchants';

  @override
  String get debtsToMove => 'Debts to move';

  @override
  String get paymentsToMove => 'Payments to move';

  @override
  String get balanceAfterMerge => 'Balance after merge';

  @override
  String get mergeMerchant => 'Merge merchant';

  @override
  String get merchantMergePreview =>
      'The following records will move to this merchant and the other merchant will be deleted. This cannot be undone.';

  @override
  String get merchantRenameFailed => 'Could not rename the merchant';

  @override
  String get merchantMergeFailed =>
      'Could not merge the merchants. No records were changed.';

  @override
  String get noOutstandingBalance => 'No outstanding balance';

  @override
  String get mostIndebted => 'Most indebted';

  @override
  String get shareStatement => 'Share account statement';

  @override
  String get statementShared => 'Account statement is ready to share';

  @override
  String get statementExportFailed => 'Could not create the account statement';

  @override
  String get appLock => 'App lock';

  @override
  String get appLockDescription =>
      'Require your phone passcode or biometrics to open the app';

  @override
  String get unlockDaftari => 'Unlock Daftari';

  @override
  String get deviceAuthenticationPrompt =>
      'Use your phone\'s passcode or biometrics to continue.';

  @override
  String get authenticateWithDevice => 'Unlock with phone';

  @override
  String get confirmDeviceAuthentication =>
      'Authenticate to change Daftari\'s app lock.';

  @override
  String get deviceAuthenticationFailed =>
      'Could not authenticate with your phone. Try again.';

  @override
  String get deviceLockRequired =>
      'Set a screen lock on your phone before enabling Daftari\'s app lock.';

  @override
  String get appLockUpdateFailed => 'Could not update the app lock setting.';

  @override
  String get lockDelay => 'Lock delay';

  @override
  String get lockImmediately => 'Immediately';

  @override
  String get lockAfter30Seconds => 'After 30 seconds';

  @override
  String get lockAfter5Minutes => 'After 5 minutes';

  @override
  String get amountOrDescriptionRequired =>
      'Enter an amount or add a description when the amount is unknown';

  @override
  String get amountNotifications => 'Notifications';

  @override
  String get incompleteDebtNotice =>
      'Set an amount for each unknown debt to clear its notification';

  @override
  String get noIncompleteDebts => 'No debts are waiting for an amount';

  @override
  String get amountUnknown => 'Amount not set';

  @override
  String get setAmount => 'Set amount';

  @override
  String get close => 'Close';

  @override
  String get editTransaction => 'Edit transaction';

  @override
  String get productDetailsOptional => 'Product details (optional)';

  @override
  String get productName => 'Product name';

  @override
  String get quantity => 'Quantity';

  @override
  String get unitPrice => 'Unit price';

  @override
  String get lineTotal => 'Line total';

  @override
  String get addProduct => 'Add product';

  @override
  String get updateProduct => 'Update product';

  @override
  String get cancelProductEdit => 'Cancel edit';

  @override
  String get itemsAmountHelper => 'Total calculated from products';

  @override
  String get pendingProductFields => 'Add the product or clear the fields';

  @override
  String confirmReplaceDebtAmount(Object amount) {
    return 'The current debt amount will be replaced by the product total: $amount. Continue?';
  }

  @override
  String get products => 'Products';

  @override
  String get numberSign => '#';

  @override
  String get productTotal => 'Total';

  @override
  String get transactionType => 'Type';

  @override
  String get shareTransaction => 'Share';

  @override
  String get transactionPdfFailed => 'Could not create the transaction PDF';

  @override
  String get transactionPdfTitle => 'Transaction details';

  @override
  String get generationDateTime => 'Generated';

  @override
  String get appBrand => 'دفتري';

  @override
  String get archive => 'Archive';

  @override
  String get archiveSearch => 'Search archived merchants';

  @override
  String get archiveEmpty => 'No archived accounts';

  @override
  String get archiveEmptyDescription =>
      'Settled accounts you archive will appear here.';

  @override
  String get archiveLoadFailed => 'Could not load the archive';

  @override
  String get archiveBatchLoadFailed => 'Could not load archived transactions';

  @override
  String archiveDateRange(Object firstDate, Object lastDate) {
    return 'Period: $firstDate to $lastDate';
  }

  @override
  String archiveTransactionsCount(Object count) {
    return 'Transactions: $count';
  }

  @override
  String archiveSettledTotal(Object amount) {
    return 'Settled total: $amount';
  }

  @override
  String archiveArchivedAt(Object date) {
    return 'Archived on: $date';
  }

  @override
  String get archiveRestore => 'Restore';

  @override
  String get archiveRestoreTitle => 'Restore this archived account?';

  @override
  String get archiveRestoreConfirmation =>
      'The transactions will return to the active account.';

  @override
  String get archiveRestoreSuccess => 'Account restored';

  @override
  String get archiveRestoreFailed => 'Could not restore the account';

  @override
  String get archivePermanentDelete => 'Delete permanently';

  @override
  String get archivePermanentDeleteTitle => 'Permanently delete this account?';

  @override
  String archivePermanentDeleteWarning(Object debtCount, Object paymentCount) {
    return 'Permanently delete $debtCount debts and $paymentCount payments? This cannot be undone.';
  }

  @override
  String get archivePermanentDeleteSuccess =>
      'Archived account permanently deleted';

  @override
  String get archivePermanentDeleteFailed =>
      'Could not permanently delete the archived account';

  @override
  String get archiveBackupFailed =>
      'Could not create a safety backup; no data was deleted.';

  @override
  String get archiveSettledTitle => 'Archive settled account';

  @override
  String get archiveSettlementUnavailable =>
      'This payment is no longer a valid settlement point to archive';

  @override
  String get archiveFailed => 'Could not archive the settled account';

  @override
  String get archiveSuccess => 'Account archived';

  @override
  String get undo => 'Undo';

  @override
  String get settlementComplete => 'Settled';

  @override
  String get archiveSettledAccount => 'Archive settled account';

  @override
  String debtsToArchive(Object count) {
    return 'Debts to archive: $count';
  }

  @override
  String paymentsToArchive(Object count) {
    return 'Payments to archive: $count';
  }

  @override
  String archiveTotalAmount(Object amount) {
    return 'Settled amount: $amount';
  }

  @override
  String get archiveAfterTransactionsStay =>
      'Transactions after this payment will stay active.';

  @override
  String get archiveRestoreLocation =>
      'You can restore these transactions from Settings > Archive.';

  @override
  String get startNewDebt => 'write your first debt';

  @override
  String get onboardingWelcomeTitle => 'Welcome to Daftari';

  @override
  String get onboardingWelcomeDescription =>
      'Record your debts and transfers easily.';

  @override
  String get onboardingLedgerTitle => 'Debts and transfers';

  @override
  String get onboardingLedgerDescription =>
      '“New debt” adds what you owe, and “New transfer” records what you paid; your balance is calculated automatically.';

  @override
  String get onboardingOfflineTitle => 'Your data stays on your phone';

  @override
  String get onboardingOfflineDescription =>
      'The app works offline and collects nothing.';

  @override
  String get onboardingBackupTitle => 'Backups and tips';

  @override
  String get onboardingBackupDescription =>
      'Back up regularly from Settings. Duplicate merchants can be merged, and settled accounts can be archived.';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingStart => 'Get started';

  @override
  String get onboardingPrevious => 'Back';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingGuide => 'User guide';

  @override
  String get onboardingSaveFailed =>
      'Couldn\'t save your progress. Please try again.';
}
