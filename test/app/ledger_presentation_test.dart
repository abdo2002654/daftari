import 'dart:math' as math;

import 'package:daftari/app/localization/app_localizations.dart';
import 'package:daftari/app/presentation/ledger_presentation.dart';
import 'package:daftari/app/theme/app_theme.dart';
import 'package:daftari/core/domain/ledger_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final ledger in LedgerType.values) {
      testWidgets(
        '${ledger.name} presentation at ${locale.languageCode} 1.5x',
        (tester) async {
          tester.view.physicalSize = const Size(800, 1200);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
              child: MaterialApp(
                locale: locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                home: Builder(
                  builder: (context) {
                    final l10n = AppLocalizations.of(context)!;
                    final presentation = LedgerPresentation.of(context);
                    return Scaffold(
                      body: Text(
                        '${presentation.tabLabel(l10n, ledger)} '
                        '${presentation.addDebtLabel(l10n, ledger)} '
                        '${presentation.addPaymentLabel(l10n, ledger)} '
                        '${presentation.topSectionLabel(l10n, ledger)} '
                        '${presentation.settledLabel(l10n, ledger)}',
                      ),
                    );
                  },
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(Text), findsOneWidget);
        },
      );
    }
  }

  test('ledger light and dark primary text contrast meets 4.5:1', () {
    for (final brightness in Brightness.values) {
      final presentation = LedgerPresentation.defaults(brightness);
      expect(
        _contrast(presentation.payablePrimary, presentation.payablePrimaryText),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(
          presentation.receivablePrimary,
          presentation.receivablePrimaryText,
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(
          presentation.receivableNeutral,
          presentation.receivableNeutralText,
        ),
        greaterThanOrEqualTo(4.5),
      );
    }
  });
}

double _contrast(Color foreground, Color background) {
  double luminance(Color color) {
    double channel(double value) {
      value /= 255;
      return value <= .03928
          ? value / 12.92
          : math.pow((value + .055) / 1.055, 2.4).toDouble();
    }

    final r = channel(color.r * 255);
    final g = channel(color.g * 255);
    final b = channel(color.b * 255);
    return .2126 * r + .7152 * g + .0722 * b;
  }

  final lighter = luminance(foreground) > luminance(background)
      ? luminance(foreground)
      : luminance(background);
  final darker = luminance(foreground) > luminance(background)
      ? luminance(background)
      : luminance(foreground);
  return (lighter + .05) / (darker + .05);
}
