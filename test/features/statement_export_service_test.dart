import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/merchants/data/merchant_repository.dart';
import 'package:daftari/features/merchants/data/statement_export_service.dart';
import 'package:daftari/features/merchants/presentation/merchant_detail_cubit.dart';
import 'package:daftari/features/payments/data/payment_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daftari/core/domain/ledger_type.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase database;
  late MerchantRepository merchants;
  late DebtRepository debts;
  late PaymentRepository payments;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    merchants = MerchantRepository(database);
    debts = DebtRepository(database);
    payments = PaymentRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'statement PDF handles long names, long lists, and 15-digit amounts',
    () async {
      final merchantName = 'تاجر طويل الاسم ${'سوداني' * 12}';
      final merchant = await merchants.create(
        merchantName,
        ledgerType: LedgerType.payable,
      );
      for (var index = 0; index < 60; index++) {
        await debts.create(
          merchantId: merchant.id,
          amount: index.isEven ? 999999999999999 : index + 1,
          description: 'عملية طويلة $index ${'ملاحظة مفصلة ' * 4}',
          ledgerType: LedgerType.payable,
        );
        await payments.create(
          merchantId: merchant.id,
          amount: index.isEven ? 1 : 999999999999999,
          description: 'تحويلة طويلة $index',
          ledgerType: LedgerType.payable,
        );
      }

      final cubit = MerchantDetailCubit(
        merchantId: merchant.id,
        merchantRepository: merchants,
        debtRepository: debts,
        paymentRepository: payments,
        ledgerType: LedgerType.payable,
      );
      await cubit.load();
      final state = cubit.state!;
      final pdf = await StatementExportService().buildPdf(
        state: state,
        locale: const Locale('ar'),
      );
      final englishPdf = await StatementExportService().buildPdf(
        state: state,
        locale: const Locale('en'),
      );
      await cubit.close();

      expect(pdf.length, greaterThan(1000));
      expect(String.fromCharCodes(pdf.take(4)), '%PDF');
      expect(englishPdf.length, greaterThan(1000));
      expect(String.fromCharCodes(englishPdf.take(4)), '%PDF');
    },
  );
}
