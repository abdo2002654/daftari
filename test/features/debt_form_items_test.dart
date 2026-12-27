import 'package:daftari/app/localization/app_localizations.dart';
import 'package:daftari/app/theme/app_theme.dart';
import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/core/di/service_locator.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/debts/presentation/debt_form_screen.dart';
import 'package:daftari/features/merchants/data/merchant_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daftari/core/domain/ledger_type.dart';

void main() {
  late AppDatabase database;
  late MerchantRepository merchants;
  late DebtRepository debts;

  setUp(() async {
    await getIt.reset();
    database = AppDatabase(NativeDatabase.memory());
    merchants = MerchantRepository(database);
    debts = DebtRepository(database);
    getIt.registerSingleton<MerchantRepository>(merchants);
    getIt.registerSingleton<DebtRepository>(debts);
  });

  tearDown(() async {
    await getIt.reset();
    await database.close();
  });

  testWidgets('items drive the debt amount and last removal clears it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final merchant = await merchants.create(
      'Current Store',
      ledgerType: LedgerType.payable,
    );
    await tester.pumpWidget(_app(merchant.id));
    await tester.pumpAndSettle();

    await tester.tap(find.text('تفاصيل المنتجات (اختياري)'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('debt-item-name-field')),
      'قهوة طويلة الاسم Mixed',
    );
    await tester.enterText(
      find.byKey(const Key('debt-item-quantity-field')),
      '٢٫٥',
    );
    await tester.enterText(
      find.byKey(const Key('debt-item-unit-price-field')),
      '٣٣٣',
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('debt-item-add-button')))
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.byKey(const Key('debt-item-add-button')));
    await tester.pumpAndSettle();

    final amountField = tester.widget<TextField>(
      find.byKey(const Key('debt-amount-field')),
    );
    expect(amountField.enabled, isFalse);
    expect(amountField.controller?.text, '833');
    final chip = tester.widget<InputChip>(
      find.byKey(const Key('debt-item-chip-0')),
    );
    expect(chip.label.toString(), isNotEmpty);
    chip.onDeleted!();
    await tester.pumpAndSettle();
    final clearedAmountField = tester.widget<TextField>(
      find.byKey(const Key('debt-amount-field')),
    );
    expect(clearedAmountField.enabled, isTrue);
    expect(clearedAmountField.controller?.text, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('partial product input blocks saving and chip tap edits it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final merchant = await merchants.create(
      'Edit Store',
      ledgerType: LedgerType.payable,
    );
    await tester.pumpWidget(_app(merchant.id));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تفاصيل المنتجات (اختياري)'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('debt-item-name-field')),
      'Tea',
    );
    await tester.pumpAndSettle();
    final submitButton = find.byKey(const Key('debt-form-submit-button'));
    await tester.scrollUntilVisible(
      submitButton,
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(submitButton);
    await tester.pumpAndSettle();
    expect(find.text('أضف المنتج أو امسح الحقول'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('debt-item-unit-price-field')),
      '100',
    );
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('debt-item-add-button')))
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.byKey(const Key('debt-item-add-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('debt-item-chip-0')));
    await tester.pumpAndSettle();
    expect(find.text('تحديث المنتج'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('debt-item-name-field')))
          .controller
          ?.text,
      'Tea',
    );
    await tester.enterText(
      find.byKey(const Key('debt-item-unit-price-field')),
      '150',
    );
    await tester.tap(find.byKey(const Key('debt-item-add-button')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('debt-amount-field')))
          .controller
          ?.text,
      '150',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('editing a manual debt confirms replacing its amount', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final merchant = await merchants.create(
      'Legacy Store',
      ledgerType: LedgerType.payable,
    );
    final debt = await debts.create(
      merchantId: merchant.id,
      amount: 500,
      ledgerType: LedgerType.payable,
    );
    await tester.pumpWidget(_app(merchant.id, debtId: debt.id));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تفاصيل المنتجات (اختياري)'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('debt-item-name-field')),
      'Coffee',
    );
    await tester.enterText(
      find.byKey(const Key('debt-item-unit-price-field')),
      '200',
    );
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('debt-item-add-button')))
          .onPressed,
      isNotNull,
    );
    await tester.ensureVisible(find.byKey(const Key('debt-item-add-button')));
    await tester.tap(find.byKey(const Key('debt-item-add-button')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('سيتم استبدال مبلغ الدين الحالي'),
      findsOneWidget,
    );
    await tester.tap(find.text('تأكيد'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('debt-amount-field')))
          .controller
          ?.text,
      '200',
    );
    expect(tester.takeException(), isNull);
  });
}

Widget _app(int merchantId, {int? debtId}) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: AppTheme.light(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: const TextScaler.linear(1.5)),
      child: child!,
    ),
    home: DebtFormScreen(
      merchantId: merchantId,
      debtId: debtId,
      ledgerType: LedgerType.payable,
    ),
  );
}
