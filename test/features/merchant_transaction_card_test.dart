import 'package:daftari/app/localization/app_localizations.dart';
import 'package:daftari/app/theme/app_theme.dart';
import 'package:daftari/features/merchants/presentation/merchant_transaction_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final textScale in [1.0, 1.5]) {
    testWidgets(
      'merchant transaction card shows its details at ${textScale}x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const note =
            'ملاحظة طويلة لاختبار عرض تفاصيل المعاملة كاملة دون تجاوز المساحة المتاحة';
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  MerchantTransactionCard(
                    isDebt: true,
                    amount: 1000000,
                    date: '١٤ ديسمبر ٢٠٢٦',
                    runningBalance: 1000000,
                    note: note,
                    badge: const Icon(Icons.error_outline),
                    receipt: const Text('إيصال'),
                    receiptTooltip: 'عرض الإيصال',
                    onOpen: () {},
                    onReceiptTap: () {},
                    onEdit: () {},
                    onDelete: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('دين'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
        expect(find.text('+SDG 1,000,000'), findsOneWidget);
        expect(
          find.textContaining('الرصيد بعد المعاملة: SDG 1,000,000'),
          findsOneWidget,
        );
        expect(find.text(note), findsOneWidget);
        expect(find.text('إيصال'), findsOneWidget);
        expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
        expect(find.byIcon(Icons.delete_outline), findsOneWidget);

        final debtType = tester.widget<Text>(find.text('دين'));
        expect(debtType.style?.fontFamily, 'GoogleSans');
        expect(debtType.style?.fontFamilyFallback, ['Cairo']);
        expect(debtType.style?.height, 1.3);
        final noteWidget = tester.widget<Text>(find.text(note));
        expect(noteWidget.maxLines, 2);
        expect(noteWidget.overflow, TextOverflow.ellipsis);
        final actionButtons = find.descendant(
          of: find.byType(MerchantTransactionCard),
          matching: find.byType(IconButton),
        );
        expect(actionButtons, findsNWidgets(2));
        for (var index = 0; index < 2; index++) {
          expect(
            tester.getSize(actionButtons.at(index)).height,
            greaterThanOrEqualTo(48),
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
