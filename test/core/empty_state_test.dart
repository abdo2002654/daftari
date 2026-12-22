import 'package:daftari/app/localization/app_localizations.dart';
import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/core/di/service_locator.dart';
import 'package:daftari/core/widgets/empty_state.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/merchants/data/merchant_repository.dart';
import 'package:daftari/features/merchants/presentation/merchant_balances_screen.dart';
import 'package:daftari/features/merchants/presentation/merchants_screen.dart';
import 'package:daftari/features/payments/data/payment_repository.dart';
import 'package:daftari/features/payments/presentation/payments_history_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    await getIt.reset();
    database = AppDatabase(NativeDatabase.memory());
    getIt.registerSingleton<AppDatabase>(database);
    getIt.registerSingleton(MerchantRepository(database));
    getIt.registerSingleton(DebtRepository(database));
    getIt.registerSingleton(PaymentRepository(database));
  });

  tearDown(() async {
    await getIt.reset();
    await database.close();
  });

  const illustrations = {
    'No debts': 'assets/illustrations/empty_debts.svg',
    'No balance': 'assets/illustrations/empty_balance.svg',
    'No merchants': 'assets/illustrations/empty_merchants.svg',
    'No transactions': 'assets/illustrations/empty_transactions.svg',
  };

  for (final entry in illustrations.entries) {
    testWidgets('${entry.key} empty state displays its SVG', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EmptyState(
              icon: Icons.inbox_outlined,
              title: entry.key,
              illustrationAsset: entry.value,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.text(entry.key), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('empty debt and balance lists use their matching illustrations', (
    tester,
  ) async {
    await tester.pumpWidget(
      _localizedApp(
        const MerchantBalancesScreen(type: MerchantBalanceType.due),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No outstanding debts'), findsOneWidget);
    expect(find.byType(SvgPicture), findsOneWidget);

    await tester.pumpWidget(
      _localizedApp(
        const MerchantBalancesScreen(type: MerchantBalanceType.credit),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No merchants currently owe you'), findsOneWidget);
    expect(find.byType(SvgPicture), findsOneWidget);
  });

  testWidgets('empty merchants and transaction views show an illustration', (
    tester,
  ) async {
    await tester.pumpWidget(_localizedApp(const MerchantsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('no merchants created yet'), findsOneWidget);
    expect(find.byType(SvgPicture), findsOneWidget);

    await tester.pumpWidget(_localizedApp(const PaymentsHistoryScreen()));
    await tester.pumpAndSettle();
    expect(find.text('No payments yet'), findsOneWidget);
    expect(find.byType(SvgPicture), findsOneWidget);
  });
}

Widget _localizedApp(Widget home) {
  return MaterialApp(
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: home,
  );
}
