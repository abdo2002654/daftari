import 'package:daftari/core/utils/ledger_calculator.dart';
import 'package:daftari/core/utils/merchant_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LedgerCalculator', () {
    test('debt increases balance and payment decreases it', () {
      final entries = [
        const LedgerEntry(
          id: 1,
          createdAt: '2026-12-08T08:00:00Z',
          transactionDate: '2026-12-08',
          amount: 100,
          isDebt: true,
        ),
        const LedgerEntry(
          id: 2,
          createdAt: '2026-12-08T09:00:00Z',
          transactionDate: '2026-12-08',
          amount: 30,
          isDebt: false,
        ),
      ];

      expect(LedgerCalculator.balance(entries), 70);
    });

    test('negative balances and settled balances are allowed', () {
      final entries = [
        const LedgerEntry(
          id: 1,
          createdAt: '2026-12-08T08:00:00Z',
          transactionDate: '2026-12-08',
          amount: 50,
          isDebt: true,
        ),
        const LedgerEntry(
          id: 2,
          createdAt: '2026-12-08T09:00:00Z',
          transactionDate: '2026-12-08',
          amount: 80,
          isDebt: false,
        ),
      ];

      expect(LedgerCalculator.balance(entries), -30);
      expect(LedgerCalculator.accountStatus(-30), 'credit');

      final settled = [
        ...entries,
        const LedgerEntry(
          id: 3,
          createdAt: '2026-12-08T10:00:00Z',
          transactionDate: '2026-12-08',
          amount: 30,
          isDebt: true,
        ),
      ];
      expect(LedgerCalculator.balance(settled), 0);
      expect(LedgerCalculator.accountStatus(0), 'settled');
    });

    test('timeline sorts newest first and preserves each running balance', () {
      final entries = [
        const LedgerEntry(
          id: 2,
          createdAt: '2026-12-08T09:00:00Z',
          transactionDate: '2026-12-08',
          amount: 20,
          isDebt: false,
        ),
        const LedgerEntry(
          id: 1,
          createdAt: '2026-12-08T08:00:00Z',
          transactionDate: '2026-12-08',
          amount: 100,
          isDebt: true,
        ),
      ];

      final timeline = LedgerCalculator.timeline(entries);
      expect(timeline.map((item) => item.entry.id), [2, 1]);
      expect(timeline.map((item) => item.runningBalance), [80, 100]);
      expect(timeline.first.runningBalance, LedgerCalculator.balance(entries));
    });

    test('same dates order by creation time then id descending', () {
      final entries = [
        const LedgerEntry(
          id: 2,
          createdAt: '2026-12-08T08:00:00Z',
          transactionDate: '2026-12-08',
          amount: 10,
          isDebt: false,
        ),
        const LedgerEntry(
          id: 1,
          createdAt: '2026-12-08T08:00:00Z',
          transactionDate: '2026-12-08',
          amount: 50,
          isDebt: true,
        ),
      ];

      final timeline = LedgerCalculator.timeline(entries);
      expect(timeline.map((item) => item.entry.id), [2, 1]);
      expect(timeline.map((item) => item.runningBalance), [40, 50]);
    });

    test('transaction date sorts ahead of entry time', () {
      final entries = [
        const LedgerEntry(
          id: 1,
          createdAt: '2026-12-09T08:00:00Z',
          transactionDate: '2026-12-07',
          amount: 10,
          isDebt: true,
        ),
        const LedgerEntry(
          id: 2,
          createdAt: '2026-12-08T08:00:00Z',
          transactionDate: '2026-12-08',
          amount: 20,
          isDebt: false,
        ),
      ];

      expect(
        LedgerCalculator.timeline(entries).map((position) => position.entry.id),
        [2, 1],
      );
    });
  });

  test('merchant normalization trims and collapses whitespace', () {
    expect(MerchantNormalizer.normalize('  Omar   Store '), 'omar store');
  });

  test('merchant normalization removes Arabic diacritics and tatweel', () {
    expect(MerchantNormalizer.normalize('مُحَمَّد'), 'محمد');
    expect(MerchantNormalizer.normalize('تـاجـر'), 'تاجر');
  });

  test('merchant normalization unifies Arabic letter variants', () {
    expect(MerchantNormalizer.normalize('أإآ'), 'ااا');
    expect(MerchantNormalizer.normalize('على'), 'علي');
    expect(MerchantNormalizer.normalize('مدرسة'), 'مدرسه');
  });

  test(
    'merchant normalization converts Arabic digits and lowercases Latin',
    () {
      expect(MerchantNormalizer.normalize('STORE ١٢٣'), 'store 123');
      expect(MerchantNormalizer.normalize('SHOP ۱۲۳'), 'shop 123');
    },
  );
}
