// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'دفتري';

  @override
  String get dashboard => 'لوحة التحكم';

  @override
  String get stats => 'الإحصائيات';

  @override
  String get statsComingSoon => 'الإحصائيات قريباً';

  @override
  String get startTab => 'التبويب الافتتاحي';

  @override
  String get startTabMerchants => 'التجار';

  @override
  String get startTabCustomers => 'العملاء';

  @override
  String get startTabLastUsed => 'آخر تبويب مستخدم';

  @override
  String get onboardingChoiceTitle => 'اختر طريقة استخدام دفتري';

  @override
  String get onboardingChoiceDescription => 'اختر ما تريد إدارته';

  @override
  String get onboardingChoiceMerchants => 'التجار';

  @override
  String get onboardingChoiceCustomers => 'العملاء';

  @override
  String get onboardingChoiceBoth => 'التجار والعملاء';

  @override
  String get merchants => 'التجار';

  @override
  String get customers => 'العملاء';

  @override
  String get addCreditSale => 'إضافة بيع آجل';

  @override
  String get addCollection => 'إضافة تحصيل';

  @override
  String get creditSaleType => 'بيع آجل';

  @override
  String get collectionType => 'تحصيل';

  @override
  String get mostIndebtedCustomers => 'أكثر العملاء مديونية';

  @override
  String get settledPayable => 'حساب مدفوع';

  @override
  String get settledReceivable => 'حساب مسدد';

  @override
  String get receivableEmptyMerchants => 'لا يوجد عملاء';

  @override
  String get receivableEmptyTransactions => 'لا توجد معاملات';

  @override
  String get creditSaleFormTitle => 'إضافة بيع آجل';

  @override
  String get collectionFormTitle => 'إضافة تحصيل';

  @override
  String get archiveConfirmation => 'هل تريد أرشفة هذا العنصر؟';

  @override
  String get deleteConfirmation => 'هل تريد الحذف؟';

  @override
  String get mergeConfirmation => 'هل تريد دمج التجار؟';

  @override
  String get receivableOwedToMe => 'مستحق لي';

  @override
  String get receivableCustomerAdvance => 'سلف العميل';

  @override
  String get noReceivables => 'لا توجد مستحقات';

  @override
  String get totalCreditSales => 'إجمالي المبيعات الآجلة';

  @override
  String get totalCollections => 'إجمالي التحصيلات';

  @override
  String get settings => 'الإعدادات';

  @override
  String get debts => 'الديون';

  @override
  String get payments => 'التحويلات';

  @override
  String get addDebt => 'دين جديد';

  @override
  String get addPayment => 'تحويلة جديدة';

  @override
  String get merchantName => 'اسم التاجر';

  @override
  String get amount => 'المبلغ';

  @override
  String get description => 'الوصف';

  @override
  String get save => 'حفظ';

  @override
  String get positiveAmountRequired => 'أدخل مبلغاً أكبر من صفر';

  @override
  String get comingSoon => 'قريباً';

  @override
  String get language => 'اللغة';

  @override
  String get storeName => 'اسم المتجر';

  @override
  String get theme => 'المظهر';

  @override
  String get systemTheme => 'النظام';

  @override
  String get lightTheme => 'فاتح';

  @override
  String get darkTheme => 'داكن';

  @override
  String get netBalance => 'صافي الحساب';

  @override
  String get merchantCount => 'عدد التجار';

  @override
  String get recentOperations => 'آخر المعاملات';

  @override
  String get noMerchants => 'لا يوجد أي تاجر بعد';

  @override
  String get noOperations => 'لا توجد عمليات بعد';

  @override
  String get merchantDetails => 'تفاصيل التاجر';

  @override
  String get due => 'المتبقي عليك';

  @override
  String get settled => 'حساب صافي';

  @override
  String get credit => 'رصيد لصالحك';

  @override
  String get totalDebts => 'إجمالي الديون';

  @override
  String get owedToYou => 'الرصيد لصالحك';

  @override
  String get totalPayments => 'إجمالي التحويلات';

  @override
  String get currentBalance => 'الرصيد الحالي';

  @override
  String balanceAfterTransaction(Object balance) {
    return 'الرصيد بعد المعاملة: $balance';
  }

  @override
  String get timeline => 'قائمة المعاملات';

  @override
  String get delete => 'حذف';

  @override
  String get cancel => 'إلغاء';

  @override
  String get confirm => 'تأكيد';

  @override
  String get noOwedMerchants => 'لا يوجد رصيد إضافي';

  @override
  String get deleteDebtConfirm => 'هل تريد حذف هذا الدين؟';

  @override
  String get deletePaymentConfirm => 'هل تريد حذف هذه التحويلة؟';

  @override
  String get deleteMerchantConfirm => 'هل تريد حذف هذا التاجر؟';

  @override
  String get merchantHasRecords =>
      'لا يمكن حذف التاجر لوجود ديون أو تحويلات أو حسابات مؤرشفة مرتبطة به';

  @override
  String get search => 'بحث';

  @override
  String get backup => 'النسخ الاحتياطي';

  @override
  String get restore => 'استعادة نسخة احتياطية';

  @override
  String get appInfo => 'معلومات التطبيق';

  @override
  String get version => 'الإصدار';

  @override
  String get imageSoon => 'إدارة الصور ستكون في المرحلة التالية';

  @override
  String get edit => 'تعديل';

  @override
  String get fromGallery => 'من المعرض';

  @override
  String get fromCamera => 'التقاط صورة';

  @override
  String get removeReceipt => 'حذف الإشعار';

  @override
  String get viewReceipt => 'عرض الإشعار';

  @override
  String get backupFailed => 'تعذر إنشاء النسخة الاحتياطية';

  @override
  String get backupSuccess => 'تم إنشاء النسخة الاحتياطية';

  @override
  String get backupReminder => 'لم تنشئ نسخة احتياطية منذ أكثر من 7 أيام';

  @override
  String get backupNow => 'نسخ احتياطي الآن';

  @override
  String get dismiss => 'إخفاء';

  @override
  String get restoreFailed => 'تعذرت الاستعادة؛ تم الاحتفاظ ببياناتك السابقة';

  @override
  String get restoreInvalid => 'ملف النسخة الاحتياطية تالف أو غير صالح';

  @override
  String get restoreUnsupported => 'إصدار قاعدة البيانات في النسخة غير مدعوم';

  @override
  String get restoreRecoveryRequired =>
      'تعذرت الاستعادة الآمنة. أعد فتح التطبيق لاسترجاع بياناتك السابقة';

  @override
  String get restoreSuccess => 'تمت استعادة النسخة الاحتياطية';

  @override
  String get dashboardLoadFailed => 'تعذر تحميل بيانات لوحة التحكم';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get transactionDetails => 'تفاصيل العملية';

  @override
  String get debtType => 'دين';

  @override
  String get paymentType => 'تحويلة';

  @override
  String get date => 'التاريخ';

  @override
  String get transactionDate => 'تاريخ العملية';

  @override
  String get transactionLoadFailed => 'تعذر تحميل تفاصيل العملية';

  @override
  String get transactionDeleteFailed => 'تعذر حذف العملية';

  @override
  String get receiptCleanupFailed => 'حُذفت العملية، لكن تعذر حذف الإيصال';

  @override
  String get transactionNotFound => 'العملية غير موجودة';

  @override
  String get recordsLoadFailed => 'تعذر تحميل السجلات';

  @override
  String get noOutstandingDebts => 'لا توجد ديون غير مسددة';

  @override
  String get noPayments => 'لا توجد تحويلات بعد';

  @override
  String get addReceipt => 'إضافة إيصال';

  @override
  String get matchingMerchantQuestion =>
      'استخدام التاجر الموجود أم إنشاء تاجر جديد؟';

  @override
  String get createNewMerchant => 'إنشاء تاجر جديد';

  @override
  String get saveFailed => 'تعذر حفظ العملية';

  @override
  String get renameMerchant => 'إعادة تسمية التاجر';

  @override
  String get merchantNameRequired => 'أدخل اسم التاجر';

  @override
  String get renameDuplicateWarning =>
      'يوجد تاجر آخر بالاسم نفسه. هل تريد المتابعة؟';

  @override
  String get mergeMerchantIntoThis => 'دمج تاجر آخر في هذا التاجر';

  @override
  String get searchMerchants => 'ابحث عن تاجر';

  @override
  String get debtsToMove => 'الديون التي سيتم نقلها';

  @override
  String get paymentsToMove => 'التحويلات التي سيتم نقلها';

  @override
  String get balanceAfterMerge => 'الرصيد بعد الدمج';

  @override
  String get mergeMerchant => 'دمج التاجر';

  @override
  String get merchantMergePreview =>
      'سيتم نقل السجلات التالية إلى هذا التاجر وحذف التاجر الآخر. لا يمكن التراجع عن ذلك.';

  @override
  String get merchantRenameFailed => 'تعذرت إعادة تسمية التاجر';

  @override
  String get merchantMergeFailed => 'تعذر دمج التاجرين. لم يتم تغيير السجلات.';

  @override
  String get noOutstandingBalance => 'لا توجد مستحقات';

  @override
  String get mostIndebted => 'الأكثر مديونية';

  @override
  String get shareStatement => 'مشاركة كشف الحساب';

  @override
  String get statementShared => 'تم تجهيز كشف الحساب للمشاركة';

  @override
  String get statementExportFailed => 'تعذر إنشاء كشف الحساب';

  @override
  String get appLock => 'قفل التطبيق';

  @override
  String get appLockDescription =>
      'اطلب رمز قفل الهاتف أو المصادقة الحيوية لفتح التطبيق';

  @override
  String get unlockDaftari => 'فتح دفتري';

  @override
  String get deviceAuthenticationPrompt =>
      'استخدم رمز قفل هاتفك أو المصادقة الحيوية للمتابعة.';

  @override
  String get authenticateWithDevice => 'فتح باستخدام الهاتف';

  @override
  String get confirmDeviceAuthentication =>
      'تحقق من هويتك لتغيير قفل تطبيق دفتري.';

  @override
  String get deviceAuthenticationFailed =>
      'تعذرت المصادقة باستخدام هاتفك. حاول مرة أخرى.';

  @override
  String get deviceLockRequired =>
      'عيّن قفلاً للشاشة على هاتفك قبل تفعيل قفل تطبيق دفتري.';

  @override
  String get appLockUpdateFailed => 'تعذر تحديث إعداد قفل التطبيق.';

  @override
  String get lockDelay => 'تأخير القفل';

  @override
  String get lockImmediately => 'فوراً';

  @override
  String get lockAfter30Seconds => 'بعد 30 ثانية';

  @override
  String get lockAfter5Minutes => 'بعد 5 دقائق';

  @override
  String get amountOrDescriptionRequired =>
      'أدخل مبلغاً أو اكتب وصفاً عند عدم معرفة المبلغ';

  @override
  String get amountNotifications => 'الإشعارات';

  @override
  String get incompleteDebtNotice => 'أضف مبلغ كل دين غير محدد لإغلاق إشعاره';

  @override
  String get noIncompleteDebts => 'لا توجد ديون تنتظر تحديد المبلغ';

  @override
  String get amountUnknown => 'المبلغ غير محدد';

  @override
  String get setAmount => 'تحديد المبلغ';

  @override
  String get close => 'إغلاق';

  @override
  String get editTransaction => 'تعديل العملية';

  @override
  String get productDetailsOptional => 'تفاصيل المنتجات (اختياري)';

  @override
  String get productName => 'اسم المنتج';

  @override
  String get quantity => 'الكمية';

  @override
  String get unitPrice => 'سعر الوحدة';

  @override
  String get lineTotal => 'الإجمالي';

  @override
  String get addProduct => 'إضافة المنتج';

  @override
  String get updateProduct => 'تحديث المنتج';

  @override
  String get cancelProductEdit => 'إلغاء التعديل';

  @override
  String get itemsAmountHelper => 'المجموع محسوب من المنتجات';

  @override
  String get pendingProductFields => 'أضف المنتج أو امسح الحقول';

  @override
  String confirmReplaceDebtAmount(Object amount) {
    return 'سيتم استبدال مبلغ الدين الحالي بمجموع المنتجات: $amount. هل تريد المتابعة؟';
  }

  @override
  String get products => 'المنتجات';

  @override
  String get numberSign => '#';

  @override
  String get productTotal => 'المجموع';

  @override
  String get transactionType => 'النوع';

  @override
  String get shareTransaction => 'مشاركة';

  @override
  String get transactionPdfFailed => 'تعذر إنشاء ملف المعاملة';

  @override
  String get transactionPdfTitle => 'تفاصيل المعاملة';

  @override
  String get generationDateTime => 'تاريخ ووقت الإنشاء';

  @override
  String get appBrand => 'دفتري';

  @override
  String get archive => 'الأرشيف';

  @override
  String get archiveSearch => 'ابحث عن تاجر في الأرشيف';

  @override
  String get archiveEmpty => 'لا توجد حسابات مؤرشفة';

  @override
  String get archiveEmptyDescription =>
      'ستظهر هنا الحسابات المسددة التي تمت أرشفتها.';

  @override
  String get archiveLoadFailed => 'تعذر تحميل الأرشيف';

  @override
  String get archiveBatchLoadFailed => 'تعذر تحميل معاملات الحساب المؤرشف';

  @override
  String archiveDateRange(Object firstDate, Object lastDate) {
    return 'الفترة: $firstDate إلى $lastDate';
  }

  @override
  String archiveTransactionsCount(Object count) {
    return 'عدد المعاملات: $count';
  }

  @override
  String archiveSettledTotal(Object amount) {
    return 'إجمالي المبلغ المسدد: $amount';
  }

  @override
  String archiveArchivedAt(Object date) {
    return 'تاريخ الأرشفة: $date';
  }

  @override
  String get archiveRestore => 'استعادة';

  @override
  String get archiveRestoreTitle => 'استعادة الحساب المؤرشف؟';

  @override
  String get archiveRestoreConfirmation => 'ستعود المعاملات إلى الحساب النشط.';

  @override
  String get archiveRestoreSuccess => 'تمت استعادة الحساب';

  @override
  String get archiveRestoreFailed => 'تعذرت استعادة الحساب';

  @override
  String get archivePermanentDelete => 'حذف نهائي';

  @override
  String get archivePermanentDeleteTitle => 'حذف الحساب نهائياً؟';

  @override
  String archivePermanentDeleteWarning(Object debtCount, Object paymentCount) {
    return 'سيتم حذف $debtCount دين و$paymentCount تحويلة نهائياً. لا يمكن التراجع عن ذلك.';
  }

  @override
  String get archivePermanentDeleteSuccess => 'تم حذف الحساب المؤرشف نهائياً';

  @override
  String get archivePermanentDeleteFailed => 'تعذر حذف الحساب المؤرشف';

  @override
  String get archiveBackupFailed =>
      'تعذر إنشاء نسخة أمان؛ لم يتم حذف أي بيانات.';

  @override
  String get archiveSettledTitle => 'أرشفة الحساب المسدد';

  @override
  String get archiveSettlementUnavailable =>
      'لم تعد هذه التحويلة نقطة تسوية صالحة للأرشفة';

  @override
  String get archiveFailed => 'تعذرت أرشفة الحساب المسدد';

  @override
  String get archiveSuccess => 'تمت أرشفة الحساب';

  @override
  String get undo => 'تراجع';

  @override
  String get settlementComplete => 'تمت التسوية';

  @override
  String get archiveSettledAccount => 'أرشفة الحساب المسدد';

  @override
  String debtsToArchive(Object count) {
    return 'الديون التي ستتم أرشفتها: $count';
  }

  @override
  String paymentsToArchive(Object count) {
    return 'التحويلات التي ستتم أرشفتها: $count';
  }

  @override
  String archiveTotalAmount(Object amount) {
    return 'إجمالي مبلغ التسوية: $amount';
  }

  @override
  String get archiveAfterTransactionsStay =>
      'ستبقى المعاملات التي تلي هذه التحويلة نشطة.';

  @override
  String get archiveRestoreLocation =>
      'يمكنك استعادة هذه المعاملات من الإعدادات > الأرشيف.';

  @override
  String get startNewDebt => 'سجل أول دين';

  @override
  String get onboardingWelcomeTitle => 'مرحباً بك في دفتري';

  @override
  String get onboardingWelcomeDescription => 'سجّل ديونك وتحويلاتك بسهولة.';

  @override
  String get onboardingLedgerTitle => 'الديون والتحويلات';

  @override
  String get onboardingLedgerDescription =>
      'يضيف «دين جديد» ما تدين به، وتسجل «تحويلة جديدة» ما دفعته؛ ويُحسب الرصيد تلقائياً.';

  @override
  String get onboardingOfflineTitle => 'بياناتك على هاتفك';

  @override
  String get onboardingOfflineDescription =>
      'يعمل التطبيق دون اتصال بالإنترنت ولا يجمع أي بيانات.';

  @override
  String get onboardingBackupTitle => 'النسخ الاحتياطي ونصائح';

  @override
  String get onboardingBackupDescription =>
      'أنشئ نسخاً احتياطية بانتظام من الإعدادات. يمكنك دمج التجار المكررين وأرشفة الحسابات المسددة.';

  @override
  String get onboardingNext => 'التالي';

  @override
  String get onboardingStart => 'ابدأ';

  @override
  String get onboardingPrevious => 'السابق';

  @override
  String get onboardingSkip => 'تخطي';

  @override
  String get onboardingGuide => 'دليل الاستخدام';

  @override
  String get onboardingSaveFailed => 'تعذر حفظ تقدمك. حاول مرة أخرى.';
}
