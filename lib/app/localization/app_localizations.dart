import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'localization/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In ar, this message translates to:
  /// **'دفتري'**
  String get appTitle;

  /// No description provided for @dashboard.
  ///
  /// In ar, this message translates to:
  /// **'لوحة التحكم'**
  String get dashboard;

  /// No description provided for @stats.
  ///
  /// In ar, this message translates to:
  /// **'الإحصائيات'**
  String get stats;

  /// No description provided for @statsComingSoon.
  ///
  /// In ar, this message translates to:
  /// **'الإحصائيات قريباً'**
  String get statsComingSoon;

  /// No description provided for @startTab.
  ///
  /// In ar, this message translates to:
  /// **'التبويب الافتتاحي'**
  String get startTab;

  /// No description provided for @startTabMerchants.
  ///
  /// In ar, this message translates to:
  /// **'التجار'**
  String get startTabMerchants;

  /// No description provided for @startTabCustomers.
  ///
  /// In ar, this message translates to:
  /// **'العملاء'**
  String get startTabCustomers;

  /// No description provided for @startTabLastUsed.
  ///
  /// In ar, this message translates to:
  /// **'آخر تبويب مستخدم'**
  String get startTabLastUsed;

  /// No description provided for @onboardingChoiceTitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر طريقة استخدام دفتري'**
  String get onboardingChoiceTitle;

  /// No description provided for @onboardingChoiceDescription.
  ///
  /// In ar, this message translates to:
  /// **'اختر ما تريد إدارته'**
  String get onboardingChoiceDescription;

  /// No description provided for @onboardingChoiceMerchants.
  ///
  /// In ar, this message translates to:
  /// **'التجار'**
  String get onboardingChoiceMerchants;

  /// No description provided for @onboardingChoiceCustomers.
  ///
  /// In ar, this message translates to:
  /// **'العملاء'**
  String get onboardingChoiceCustomers;

  /// No description provided for @onboardingChoiceBoth.
  ///
  /// In ar, this message translates to:
  /// **'التجار والعملاء'**
  String get onboardingChoiceBoth;

  /// No description provided for @merchants.
  ///
  /// In ar, this message translates to:
  /// **'التجار'**
  String get merchants;

  /// No description provided for @customers.
  ///
  /// In ar, this message translates to:
  /// **'العملاء'**
  String get customers;

  /// No description provided for @addCreditSale.
  ///
  /// In ar, this message translates to:
  /// **'إضافة بيع آجل'**
  String get addCreditSale;

  /// No description provided for @addCollection.
  ///
  /// In ar, this message translates to:
  /// **'إضافة تحصيل'**
  String get addCollection;

  /// No description provided for @creditSaleType.
  ///
  /// In ar, this message translates to:
  /// **'بيع آجل'**
  String get creditSaleType;

  /// No description provided for @collectionType.
  ///
  /// In ar, this message translates to:
  /// **'تحصيل'**
  String get collectionType;

  /// No description provided for @mostIndebtedCustomers.
  ///
  /// In ar, this message translates to:
  /// **'أكثر العملاء مديونية'**
  String get mostIndebtedCustomers;

  /// No description provided for @settledPayable.
  ///
  /// In ar, this message translates to:
  /// **'حساب مدفوع'**
  String get settledPayable;

  /// No description provided for @settledReceivable.
  ///
  /// In ar, this message translates to:
  /// **'حساب مسدد'**
  String get settledReceivable;

  /// No description provided for @receivableEmptyMerchants.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد عملاء'**
  String get receivableEmptyMerchants;

  /// No description provided for @receivableEmptyTransactions.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد معاملات'**
  String get receivableEmptyTransactions;

  /// No description provided for @creditSaleFormTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة بيع آجل'**
  String get creditSaleFormTitle;

  /// No description provided for @collectionFormTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة تحصيل'**
  String get collectionFormTitle;

  /// No description provided for @archiveConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد أرشفة هذا العنصر؟'**
  String get archiveConfirmation;

  /// No description provided for @deleteConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد الحذف؟'**
  String get deleteConfirmation;

  /// No description provided for @mergeConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد دمج التجار؟'**
  String get mergeConfirmation;

  /// No description provided for @receivableOwedToMe.
  ///
  /// In ar, this message translates to:
  /// **'مستحق لي'**
  String get receivableOwedToMe;

  /// No description provided for @receivableCustomerAdvance.
  ///
  /// In ar, this message translates to:
  /// **'سلف العميل'**
  String get receivableCustomerAdvance;

  /// No description provided for @noReceivables.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مستحقات'**
  String get noReceivables;

  /// No description provided for @totalCreditSales.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المبيعات الآجلة'**
  String get totalCreditSales;

  /// No description provided for @totalCollections.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي التحصيلات'**
  String get totalCollections;

  /// No description provided for @settings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settings;

  /// No description provided for @debts.
  ///
  /// In ar, this message translates to:
  /// **'الديون'**
  String get debts;

  /// No description provided for @payments.
  ///
  /// In ar, this message translates to:
  /// **'التحويلات'**
  String get payments;

  /// No description provided for @addDebt.
  ///
  /// In ar, this message translates to:
  /// **'دين جديد'**
  String get addDebt;

  /// No description provided for @addPayment.
  ///
  /// In ar, this message translates to:
  /// **'تحويلة جديدة'**
  String get addPayment;

  /// No description provided for @merchantName.
  ///
  /// In ar, this message translates to:
  /// **'اسم التاجر'**
  String get merchantName;

  /// No description provided for @amount.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ'**
  String get amount;

  /// No description provided for @description.
  ///
  /// In ar, this message translates to:
  /// **'الوصف'**
  String get description;

  /// No description provided for @save.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get save;

  /// No description provided for @positiveAmountRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل مبلغاً أكبر من صفر'**
  String get positiveAmountRequired;

  /// No description provided for @comingSoon.
  ///
  /// In ar, this message translates to:
  /// **'قريباً'**
  String get comingSoon;

  /// No description provided for @language.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get language;

  /// No description provided for @storeName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المتجر'**
  String get storeName;

  /// No description provided for @theme.
  ///
  /// In ar, this message translates to:
  /// **'المظهر'**
  String get theme;

  /// No description provided for @systemTheme.
  ///
  /// In ar, this message translates to:
  /// **'النظام'**
  String get systemTheme;

  /// No description provided for @lightTheme.
  ///
  /// In ar, this message translates to:
  /// **'فاتح'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In ar, this message translates to:
  /// **'داكن'**
  String get darkTheme;

  /// No description provided for @netBalance.
  ///
  /// In ar, this message translates to:
  /// **'صافي الحساب'**
  String get netBalance;

  /// No description provided for @merchantCount.
  ///
  /// In ar, this message translates to:
  /// **'عدد التجار'**
  String get merchantCount;

  /// No description provided for @recentOperations.
  ///
  /// In ar, this message translates to:
  /// **'آخر المعاملات'**
  String get recentOperations;

  /// No description provided for @noMerchants.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد أي تاجر بعد'**
  String get noMerchants;

  /// No description provided for @noOperations.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد عمليات بعد'**
  String get noOperations;

  /// No description provided for @merchantDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل التاجر'**
  String get merchantDetails;

  /// No description provided for @due.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي عليك'**
  String get due;

  /// No description provided for @settled.
  ///
  /// In ar, this message translates to:
  /// **'حساب صافي'**
  String get settled;

  /// No description provided for @credit.
  ///
  /// In ar, this message translates to:
  /// **'رصيد لصالحك'**
  String get credit;

  /// No description provided for @totalDebts.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الديون'**
  String get totalDebts;

  /// No description provided for @owedToYou.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد لصالحك'**
  String get owedToYou;

  /// No description provided for @totalPayments.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي التحويلات'**
  String get totalPayments;

  /// No description provided for @currentBalance.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد الحالي'**
  String get currentBalance;

  /// No description provided for @balanceAfterTransaction.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد بعد المعاملة: {balance}'**
  String balanceAfterTransaction(Object balance);

  /// No description provided for @timeline.
  ///
  /// In ar, this message translates to:
  /// **'قائمة المعاملات'**
  String get timeline;

  /// No description provided for @delete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get delete;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirm;

  /// No description provided for @noOwedMerchants.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد رصيد إضافي'**
  String get noOwedMerchants;

  /// No description provided for @deleteDebtConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد حذف هذا الدين؟'**
  String get deleteDebtConfirm;

  /// No description provided for @deletePaymentConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد حذف هذه التحويلة؟'**
  String get deletePaymentConfirm;

  /// No description provided for @deleteMerchantConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد حذف هذا التاجر؟'**
  String get deleteMerchantConfirm;

  /// No description provided for @merchantHasRecords.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن حذف التاجر لوجود ديون أو تحويلات أو حسابات مؤرشفة مرتبطة به'**
  String get merchantHasRecords;

  /// No description provided for @search.
  ///
  /// In ar, this message translates to:
  /// **'بحث'**
  String get search;

  /// No description provided for @backup.
  ///
  /// In ar, this message translates to:
  /// **'النسخ الاحتياطي'**
  String get backup;

  /// No description provided for @restore.
  ///
  /// In ar, this message translates to:
  /// **'استعادة نسخة احتياطية'**
  String get restore;

  /// No description provided for @appInfo.
  ///
  /// In ar, this message translates to:
  /// **'معلومات التطبيق'**
  String get appInfo;

  /// No description provided for @version.
  ///
  /// In ar, this message translates to:
  /// **'الإصدار'**
  String get version;

  /// No description provided for @imageSoon.
  ///
  /// In ar, this message translates to:
  /// **'إدارة الصور ستكون في المرحلة التالية'**
  String get imageSoon;

  /// No description provided for @edit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get edit;

  /// No description provided for @fromGallery.
  ///
  /// In ar, this message translates to:
  /// **'من المعرض'**
  String get fromGallery;

  /// No description provided for @fromCamera.
  ///
  /// In ar, this message translates to:
  /// **'التقاط صورة'**
  String get fromCamera;

  /// No description provided for @removeReceipt.
  ///
  /// In ar, this message translates to:
  /// **'حذف الإشعار'**
  String get removeReceipt;

  /// No description provided for @viewReceipt.
  ///
  /// In ar, this message translates to:
  /// **'عرض الإشعار'**
  String get viewReceipt;

  /// No description provided for @backupFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر إنشاء النسخة الاحتياطية'**
  String get backupFailed;

  /// No description provided for @backupSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم إنشاء النسخة الاحتياطية'**
  String get backupSuccess;

  /// No description provided for @backupReminder.
  ///
  /// In ar, this message translates to:
  /// **'لم تنشئ نسخة احتياطية منذ أكثر من 7 أيام'**
  String get backupReminder;

  /// No description provided for @backupNow.
  ///
  /// In ar, this message translates to:
  /// **'نسخ احتياطي الآن'**
  String get backupNow;

  /// No description provided for @dismiss.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء'**
  String get dismiss;

  /// No description provided for @restoreFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذرت الاستعادة؛ تم الاحتفاظ ببياناتك السابقة'**
  String get restoreFailed;

  /// No description provided for @restoreInvalid.
  ///
  /// In ar, this message translates to:
  /// **'ملف النسخة الاحتياطية تالف أو غير صالح'**
  String get restoreInvalid;

  /// No description provided for @restoreUnsupported.
  ///
  /// In ar, this message translates to:
  /// **'إصدار قاعدة البيانات في النسخة غير مدعوم'**
  String get restoreUnsupported;

  /// No description provided for @restoreRecoveryRequired.
  ///
  /// In ar, this message translates to:
  /// **'تعذرت الاستعادة الآمنة. أعد فتح التطبيق لاسترجاع بياناتك السابقة'**
  String get restoreRecoveryRequired;

  /// No description provided for @restoreSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تمت استعادة النسخة الاحتياطية'**
  String get restoreSuccess;

  /// No description provided for @dashboardLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل بيانات لوحة التحكم'**
  String get dashboardLoadFailed;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retry;

  /// No description provided for @transactionDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل العملية'**
  String get transactionDetails;

  /// No description provided for @debtType.
  ///
  /// In ar, this message translates to:
  /// **'دين'**
  String get debtType;

  /// No description provided for @paymentType.
  ///
  /// In ar, this message translates to:
  /// **'تحويلة'**
  String get paymentType;

  /// No description provided for @date.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get date;

  /// No description provided for @transactionDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ العملية'**
  String get transactionDate;

  /// No description provided for @transactionLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل تفاصيل العملية'**
  String get transactionLoadFailed;

  /// No description provided for @transactionDeleteFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حذف العملية'**
  String get transactionDeleteFailed;

  /// No description provided for @receiptCleanupFailed.
  ///
  /// In ar, this message translates to:
  /// **'حُذفت العملية، لكن تعذر حذف الإيصال'**
  String get receiptCleanupFailed;

  /// No description provided for @transactionNotFound.
  ///
  /// In ar, this message translates to:
  /// **'العملية غير موجودة'**
  String get transactionNotFound;

  /// No description provided for @recordsLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل السجلات'**
  String get recordsLoadFailed;

  /// No description provided for @noOutstandingDebts.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد ديون غير مسددة'**
  String get noOutstandingDebts;

  /// No description provided for @noPayments.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تحويلات بعد'**
  String get noPayments;

  /// No description provided for @addReceipt.
  ///
  /// In ar, this message translates to:
  /// **'إضافة إيصال'**
  String get addReceipt;

  /// No description provided for @matchingMerchantQuestion.
  ///
  /// In ar, this message translates to:
  /// **'استخدام التاجر الموجود أم إنشاء تاجر جديد؟'**
  String get matchingMerchantQuestion;

  /// No description provided for @createNewMerchant.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء تاجر جديد'**
  String get createNewMerchant;

  /// No description provided for @saveFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حفظ العملية'**
  String get saveFailed;

  /// No description provided for @renameMerchant.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تسمية التاجر'**
  String get renameMerchant;

  /// No description provided for @merchantNameRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل اسم التاجر'**
  String get merchantNameRequired;

  /// No description provided for @renameDuplicateWarning.
  ///
  /// In ar, this message translates to:
  /// **'يوجد تاجر آخر بالاسم نفسه. هل تريد المتابعة؟'**
  String get renameDuplicateWarning;

  /// No description provided for @mergeMerchantIntoThis.
  ///
  /// In ar, this message translates to:
  /// **'دمج تاجر آخر في هذا التاجر'**
  String get mergeMerchantIntoThis;

  /// No description provided for @searchMerchants.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن تاجر'**
  String get searchMerchants;

  /// No description provided for @debtsToMove.
  ///
  /// In ar, this message translates to:
  /// **'الديون التي سيتم نقلها'**
  String get debtsToMove;

  /// No description provided for @paymentsToMove.
  ///
  /// In ar, this message translates to:
  /// **'التحويلات التي سيتم نقلها'**
  String get paymentsToMove;

  /// No description provided for @balanceAfterMerge.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد بعد الدمج'**
  String get balanceAfterMerge;

  /// No description provided for @mergeMerchant.
  ///
  /// In ar, this message translates to:
  /// **'دمج التاجر'**
  String get mergeMerchant;

  /// No description provided for @merchantMergePreview.
  ///
  /// In ar, this message translates to:
  /// **'سيتم نقل السجلات التالية إلى هذا التاجر وحذف التاجر الآخر. لا يمكن التراجع عن ذلك.'**
  String get merchantMergePreview;

  /// No description provided for @merchantRenameFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذرت إعادة تسمية التاجر'**
  String get merchantRenameFailed;

  /// No description provided for @merchantMergeFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر دمج التاجرين. لم يتم تغيير السجلات.'**
  String get merchantMergeFailed;

  /// No description provided for @noOutstandingBalance.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مستحقات'**
  String get noOutstandingBalance;

  /// No description provided for @mostIndebted.
  ///
  /// In ar, this message translates to:
  /// **'الأكثر مديونية'**
  String get mostIndebted;

  /// No description provided for @shareStatement.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة كشف الحساب'**
  String get shareStatement;

  /// No description provided for @statementShared.
  ///
  /// In ar, this message translates to:
  /// **'تم تجهيز كشف الحساب للمشاركة'**
  String get statementShared;

  /// No description provided for @statementExportFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر إنشاء كشف الحساب'**
  String get statementExportFailed;

  /// No description provided for @appLock.
  ///
  /// In ar, this message translates to:
  /// **'قفل التطبيق'**
  String get appLock;

  /// No description provided for @appLockDescription.
  ///
  /// In ar, this message translates to:
  /// **'اطلب رمز قفل الهاتف أو المصادقة الحيوية لفتح التطبيق'**
  String get appLockDescription;

  /// No description provided for @unlockDaftari.
  ///
  /// In ar, this message translates to:
  /// **'فتح دفتري'**
  String get unlockDaftari;

  /// No description provided for @deviceAuthenticationPrompt.
  ///
  /// In ar, this message translates to:
  /// **'استخدم رمز قفل هاتفك أو المصادقة الحيوية للمتابعة.'**
  String get deviceAuthenticationPrompt;

  /// No description provided for @authenticateWithDevice.
  ///
  /// In ar, this message translates to:
  /// **'فتح باستخدام الهاتف'**
  String get authenticateWithDevice;

  /// No description provided for @confirmDeviceAuthentication.
  ///
  /// In ar, this message translates to:
  /// **'تحقق من هويتك لتغيير قفل تطبيق دفتري.'**
  String get confirmDeviceAuthentication;

  /// No description provided for @deviceAuthenticationFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذرت المصادقة باستخدام هاتفك. حاول مرة أخرى.'**
  String get deviceAuthenticationFailed;

  /// No description provided for @deviceLockRequired.
  ///
  /// In ar, this message translates to:
  /// **'عيّن قفلاً للشاشة على هاتفك قبل تفعيل قفل تطبيق دفتري.'**
  String get deviceLockRequired;

  /// No description provided for @appLockUpdateFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحديث إعداد قفل التطبيق.'**
  String get appLockUpdateFailed;

  /// No description provided for @lockDelay.
  ///
  /// In ar, this message translates to:
  /// **'تأخير القفل'**
  String get lockDelay;

  /// No description provided for @lockImmediately.
  ///
  /// In ar, this message translates to:
  /// **'فوراً'**
  String get lockImmediately;

  /// No description provided for @lockAfter30Seconds.
  ///
  /// In ar, this message translates to:
  /// **'بعد 30 ثانية'**
  String get lockAfter30Seconds;

  /// No description provided for @lockAfter5Minutes.
  ///
  /// In ar, this message translates to:
  /// **'بعد 5 دقائق'**
  String get lockAfter5Minutes;

  /// No description provided for @amountOrDescriptionRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل مبلغاً أو اكتب وصفاً عند عدم معرفة المبلغ'**
  String get amountOrDescriptionRequired;

  /// No description provided for @amountNotifications.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get amountNotifications;

  /// No description provided for @incompleteDebtNotice.
  ///
  /// In ar, this message translates to:
  /// **'أضف مبلغ كل دين غير محدد لإغلاق إشعاره'**
  String get incompleteDebtNotice;

  /// No description provided for @noIncompleteDebts.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد ديون تنتظر تحديد المبلغ'**
  String get noIncompleteDebts;

  /// No description provided for @amountUnknown.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ غير محدد'**
  String get amountUnknown;

  /// No description provided for @setAmount.
  ///
  /// In ar, this message translates to:
  /// **'تحديد المبلغ'**
  String get setAmount;

  /// No description provided for @close.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get close;

  /// No description provided for @editTransaction.
  ///
  /// In ar, this message translates to:
  /// **'تعديل العملية'**
  String get editTransaction;

  /// No description provided for @productDetailsOptional.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل المنتجات (اختياري)'**
  String get productDetailsOptional;

  /// No description provided for @productName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المنتج'**
  String get productName;

  /// No description provided for @quantity.
  ///
  /// In ar, this message translates to:
  /// **'الكمية'**
  String get quantity;

  /// No description provided for @unitPrice.
  ///
  /// In ar, this message translates to:
  /// **'سعر الوحدة'**
  String get unitPrice;

  /// No description provided for @lineTotal.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي'**
  String get lineTotal;

  /// No description provided for @addProduct.
  ///
  /// In ar, this message translates to:
  /// **'إضافة المنتج'**
  String get addProduct;

  /// No description provided for @updateProduct.
  ///
  /// In ar, this message translates to:
  /// **'تحديث المنتج'**
  String get updateProduct;

  /// No description provided for @cancelProductEdit.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء التعديل'**
  String get cancelProductEdit;

  /// No description provided for @itemsAmountHelper.
  ///
  /// In ar, this message translates to:
  /// **'المجموع محسوب من المنتجات'**
  String get itemsAmountHelper;

  /// No description provided for @pendingProductFields.
  ///
  /// In ar, this message translates to:
  /// **'أضف المنتج أو امسح الحقول'**
  String get pendingProductFields;

  /// No description provided for @confirmReplaceDebtAmount.
  ///
  /// In ar, this message translates to:
  /// **'سيتم استبدال مبلغ الدين الحالي بمجموع المنتجات: {amount}. هل تريد المتابعة؟'**
  String confirmReplaceDebtAmount(Object amount);

  /// No description provided for @products.
  ///
  /// In ar, this message translates to:
  /// **'المنتجات'**
  String get products;

  /// No description provided for @numberSign.
  ///
  /// In ar, this message translates to:
  /// **'#'**
  String get numberSign;

  /// No description provided for @productTotal.
  ///
  /// In ar, this message translates to:
  /// **'المجموع'**
  String get productTotal;

  /// No description provided for @transactionType.
  ///
  /// In ar, this message translates to:
  /// **'النوع'**
  String get transactionType;

  /// No description provided for @shareTransaction.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة'**
  String get shareTransaction;

  /// No description provided for @transactionPdfFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر إنشاء ملف المعاملة'**
  String get transactionPdfFailed;

  /// No description provided for @transactionPdfTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل المعاملة'**
  String get transactionPdfTitle;

  /// No description provided for @generationDateTime.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ ووقت الإنشاء'**
  String get generationDateTime;

  /// No description provided for @appBrand.
  ///
  /// In ar, this message translates to:
  /// **'دفتري'**
  String get appBrand;

  /// No description provided for @archive.
  ///
  /// In ar, this message translates to:
  /// **'الأرشيف'**
  String get archive;

  /// No description provided for @archiveSearch.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن تاجر في الأرشيف'**
  String get archiveSearch;

  /// No description provided for @archiveEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد حسابات مؤرشفة'**
  String get archiveEmpty;

  /// No description provided for @archiveEmptyDescription.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر هنا الحسابات المسددة التي تمت أرشفتها.'**
  String get archiveEmptyDescription;

  /// No description provided for @archiveLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الأرشيف'**
  String get archiveLoadFailed;

  /// No description provided for @archiveBatchLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل معاملات الحساب المؤرشف'**
  String get archiveBatchLoadFailed;

  /// No description provided for @archiveDateRange.
  ///
  /// In ar, this message translates to:
  /// **'الفترة: {firstDate} إلى {lastDate}'**
  String archiveDateRange(Object firstDate, Object lastDate);

  /// No description provided for @archiveTransactionsCount.
  ///
  /// In ar, this message translates to:
  /// **'عدد المعاملات: {count}'**
  String archiveTransactionsCount(Object count);

  /// No description provided for @archiveSettledTotal.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المبلغ المسدد: {amount}'**
  String archiveSettledTotal(Object amount);

  /// No description provided for @archiveArchivedAt.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الأرشفة: {date}'**
  String archiveArchivedAt(Object date);

  /// No description provided for @archiveRestore.
  ///
  /// In ar, this message translates to:
  /// **'استعادة'**
  String get archiveRestore;

  /// No description provided for @archiveRestoreTitle.
  ///
  /// In ar, this message translates to:
  /// **'استعادة الحساب المؤرشف؟'**
  String get archiveRestoreTitle;

  /// No description provided for @archiveRestoreConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'ستعود المعاملات إلى الحساب النشط.'**
  String get archiveRestoreConfirmation;

  /// No description provided for @archiveRestoreSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تمت استعادة الحساب'**
  String get archiveRestoreSuccess;

  /// No description provided for @archiveRestoreFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذرت استعادة الحساب'**
  String get archiveRestoreFailed;

  /// No description provided for @archivePermanentDelete.
  ///
  /// In ar, this message translates to:
  /// **'حذف نهائي'**
  String get archivePermanentDelete;

  /// No description provided for @archivePermanentDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب نهائياً؟'**
  String get archivePermanentDeleteTitle;

  /// No description provided for @archivePermanentDeleteWarning.
  ///
  /// In ar, this message translates to:
  /// **'سيتم حذف {debtCount} دين و{paymentCount} تحويلة نهائياً. لا يمكن التراجع عن ذلك.'**
  String archivePermanentDeleteWarning(Object debtCount, Object paymentCount);

  /// No description provided for @archivePermanentDeleteSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف الحساب المؤرشف نهائياً'**
  String get archivePermanentDeleteSuccess;

  /// No description provided for @archivePermanentDeleteFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حذف الحساب المؤرشف'**
  String get archivePermanentDeleteFailed;

  /// No description provided for @archiveBackupFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر إنشاء نسخة أمان؛ لم يتم حذف أي بيانات.'**
  String get archiveBackupFailed;

  /// No description provided for @archiveSettledTitle.
  ///
  /// In ar, this message translates to:
  /// **'أرشفة الحساب المسدد'**
  String get archiveSettledTitle;

  /// No description provided for @archiveSettlementUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'لم تعد هذه التحويلة نقطة تسوية صالحة للأرشفة'**
  String get archiveSettlementUnavailable;

  /// No description provided for @archiveFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذرت أرشفة الحساب المسدد'**
  String get archiveFailed;

  /// No description provided for @archiveSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تمت أرشفة الحساب'**
  String get archiveSuccess;

  /// No description provided for @undo.
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get undo;

  /// No description provided for @settlementComplete.
  ///
  /// In ar, this message translates to:
  /// **'تمت التسوية'**
  String get settlementComplete;

  /// No description provided for @archiveSettledAccount.
  ///
  /// In ar, this message translates to:
  /// **'أرشفة الحساب المسدد'**
  String get archiveSettledAccount;

  /// No description provided for @debtsToArchive.
  ///
  /// In ar, this message translates to:
  /// **'الديون التي ستتم أرشفتها: {count}'**
  String debtsToArchive(Object count);

  /// No description provided for @paymentsToArchive.
  ///
  /// In ar, this message translates to:
  /// **'التحويلات التي ستتم أرشفتها: {count}'**
  String paymentsToArchive(Object count);

  /// No description provided for @archiveTotalAmount.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي مبلغ التسوية: {amount}'**
  String archiveTotalAmount(Object amount);

  /// No description provided for @archiveAfterTransactionsStay.
  ///
  /// In ar, this message translates to:
  /// **'ستبقى المعاملات التي تلي هذه التحويلة نشطة.'**
  String get archiveAfterTransactionsStay;

  /// No description provided for @archiveRestoreLocation.
  ///
  /// In ar, this message translates to:
  /// **'يمكنك استعادة هذه المعاملات من الإعدادات > الأرشيف.'**
  String get archiveRestoreLocation;

  /// No description provided for @startNewDebt.
  ///
  /// In ar, this message translates to:
  /// **'سجل أول دين'**
  String get startNewDebt;

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In ar, this message translates to:
  /// **'مرحباً بك في دفتري'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingWelcomeDescription.
  ///
  /// In ar, this message translates to:
  /// **'سجّل ديونك وتحويلاتك بسهولة.'**
  String get onboardingWelcomeDescription;

  /// No description provided for @onboardingLedgerTitle.
  ///
  /// In ar, this message translates to:
  /// **'الديون والتحويلات'**
  String get onboardingLedgerTitle;

  /// No description provided for @onboardingLedgerDescription.
  ///
  /// In ar, this message translates to:
  /// **'يضيف «دين جديد» ما تدين به، وتسجل «تحويلة جديدة» ما دفعته؛ ويُحسب الرصيد تلقائياً.'**
  String get onboardingLedgerDescription;

  /// No description provided for @onboardingOfflineTitle.
  ///
  /// In ar, this message translates to:
  /// **'بياناتك على هاتفك'**
  String get onboardingOfflineTitle;

  /// No description provided for @onboardingOfflineDescription.
  ///
  /// In ar, this message translates to:
  /// **'يعمل التطبيق دون اتصال بالإنترنت ولا يجمع أي بيانات.'**
  String get onboardingOfflineDescription;

  /// No description provided for @onboardingBackupTitle.
  ///
  /// In ar, this message translates to:
  /// **'النسخ الاحتياطي ونصائح'**
  String get onboardingBackupTitle;

  /// No description provided for @onboardingBackupDescription.
  ///
  /// In ar, this message translates to:
  /// **'أنشئ نسخاً احتياطية بانتظام من الإعدادات. يمكنك دمج التجار المكررين وأرشفة الحسابات المسددة.'**
  String get onboardingBackupDescription;

  /// No description provided for @onboardingNext.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get onboardingNext;

  /// No description provided for @onboardingStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ'**
  String get onboardingStart;

  /// No description provided for @onboardingPrevious.
  ///
  /// In ar, this message translates to:
  /// **'السابق'**
  String get onboardingPrevious;

  /// No description provided for @onboardingSkip.
  ///
  /// In ar, this message translates to:
  /// **'تخطي'**
  String get onboardingSkip;

  /// No description provided for @onboardingGuide.
  ///
  /// In ar, this message translates to:
  /// **'دليل الاستخدام'**
  String get onboardingGuide;

  /// No description provided for @onboardingSaveFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حفظ تقدمك. حاول مرة أخرى.'**
  String get onboardingSaveFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
