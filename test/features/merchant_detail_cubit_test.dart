import 'package:daftari/core/database/app_database.dart';
import 'package:daftari/features/debts/data/debt_repository.dart';
import 'package:daftari/features/merchants/data/merchant_repository.dart';
import 'package:daftari/features/merchants/presentation/merchant_detail_cubit.dart';
import 'package:daftari/features/payments/data/payment_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daftari/core/domain/ledger_type.dart';

void main() {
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
    'timeline carries every record and its calculated running balance',
    () async {
      final merchant = await merchants.create(
        'Timeline Store',
        ledgerType: LedgerType.payable,
      );
      final firstDebt = await debts.create(
        merchantId: merchant.id,
        amount: 100,
        description: 'First debt',
        transactionDate: DateTime(2026, 1, 1),
        ledgerType: LedgerType.payable,
      );
      final payment = await payments.create(
        merchantId: merchant.id,
        amount: 30,
        description: 'First payment',
        receiptPath: 'receipt.jpg',
        transactionDate: DateTime(2026, 1, 2),
        ledgerType: LedgerType.payable,
      );
      final latestDebt = await debts.create(
        merchantId: merchant.id,
        amount: 20,
        description: 'Latest debt',
        transactionDate: DateTime(2026, 1, 3),
        ledgerType: LedgerType.payable,
      );

      final cubit = MerchantDetailCubit(
        merchantId: merchant.id,
        merchantRepository: merchants,
        debtRepository: debts,
        paymentRepository: payments,
        ledgerType: LedgerType.payable,
      );
      await cubit.load();
      final state = cubit.state!;

      expect(state.timeline.map((item) => item.entry.id), [
        latestDebt.id,
        payment.id,
        firstDebt.id,
      ]);
      expect(state.timeline.map((item) => item.runningBalance), [90, 70, 100]);
      expect(state.timeline.map((item) => item.description), [
        'Latest debt',
        'First payment',
        'First debt',
      ]);
      expect(state.timeline[1].receiptPath, 'receipt.jpg');
      expect(state.balance, 90);

      await cubit.close();
    },
  );

  test(
    'only a payment that brings the active balance to zero is a settlement',
    () async {
      final merchant = await merchants.create(
        'Settlement Store',
        ledgerType: LedgerType.payable,
      );
      await debts.create(
        merchantId: merchant.id,
        amount: 100,
        transactionDate: DateTime(2020, 1, 1),
        ledgerType: LedgerType.payable,
      );
      final partialPayment = await payments.create(
        merchantId: merchant.id,
        amount: 40,
        transactionDate: DateTime(2020, 1, 2),
        ledgerType: LedgerType.payable,
      );
      final settlingPayment = await payments.create(
        merchantId: merchant.id,
        amount: 60,
        transactionDate: DateTime(2020, 1, 3),
        ledgerType: LedgerType.payable,
      );
      final laterDebt = await debts.create(
        merchantId: merchant.id,
        amount: 20,
        transactionDate: DateTime(2020, 1, 4),
        ledgerType: LedgerType.payable,
      );
      final cubit = MerchantDetailCubit(
        merchantId: merchant.id,
        merchantRepository: merchants,
        debtRepository: debts,
        paymentRepository: payments,
        ledgerType: LedgerType.payable,
      );
      await cubit.load();

      final partial = cubit.state!.timeline.singleWhere(
        (item) => !item.entry.isDebt && item.entry.id == partialPayment.id,
      );
      final settling = cubit.state!.timeline.singleWhere(
        (item) => !item.entry.isDebt && item.entry.id == settlingPayment.id,
      );
      final debtAfter = cubit.state!.timeline.singleWhere(
        (item) => item.entry.isDebt && item.entry.id == laterDebt.id,
      );
      expect(partial.runningBalance, 60);
      expect(partial.isSettlementPayment, isFalse);
      expect(settling.runningBalance, 0);
      expect(settling.isSettlementPayment, isTrue);
      expect(debtAfter.isSettlementPayment, isFalse);

      await cubit.close();
    },
  );
}
