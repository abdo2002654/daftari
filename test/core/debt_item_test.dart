import 'package:daftari/features/debts/domain/debt_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('line totals round half up using integer math', () {
    expect(DebtItemCalculator.lineTotal(2500, 333), 833);
    expect(DebtItemCalculator.lineTotal(1000, 200), 200);
    expect(DebtItemCalculator.lineTotal(1500, 1), 2);
  });

  test('quantity parser accepts localized digits and decimal separators', () {
    expect(DebtItemCalculator.parseQuantityMilli('2.5'), 2500);
    expect(DebtItemCalculator.parseQuantityMilli('٢٫٥'), 2500);
    expect(DebtItemCalculator.parseQuantityMilli('۲,۵'), 2500);
    expect(DebtItemCalculator.parseQuantityMilli('0.001'), 1);
    expect(DebtItemCalculator.parseQuantityMilli('1.0001'), isNull);
    expect(DebtItemCalculator.parseQuantityMilli('0'), isNull);
    expect(DebtItemCalculator.parseQuantityMilli('1000000'), 1000000000);
    expect(DebtItemCalculator.parseQuantityMilli('1000000.001'), isNull);
  });

  test('limits reject invalid prices and values that exceed supported totals', () {
    expect(DebtItemCalculator.parseUnitPrice('١٢٣'), 123);
    expect(DebtItemCalculator.parseUnitPrice('0'), isNull);
    expect(DebtItemCalculator.parseUnitPrice('1000000000001'), isNull);
    expect(
      () => DebtItemCalculator.lineTotal(1000000000, 1000000000000),
      throwsArgumentError,
    );
    expect(
      DebtItemCalculator.total([
        const DebtItemInput(name: 'A', quantityMilli: 1000, unitPrice: 1),
        const DebtItemInput(name: 'B', quantityMilli: 1000, unitPrice: 1),
      ]),
      2,
    );
    expect(
      () => DebtItemCalculator.total([
        const DebtItemInput(name: '  ', quantityMilli: 1000, unitPrice: 1),
      ]),
      throwsArgumentError,
    );
    expect(
      () => DebtItemCalculator.total(
        List.generate(
          maximumDebtItemCount + 1,
          (index) => DebtItemInput(
            name: 'Item $index',
            quantityMilli: 1000,
            unitPrice: 1,
          ),
        ),
      ),
      throwsArgumentError,
    );
  });

  test('quantity display omits trailing zeros', () {
    expect(DebtItemCalculator.formatQuantity(1000), '1');
    expect(DebtItemCalculator.formatQuantity(1250), '1.25');
    expect(DebtItemCalculator.formatQuantity(1001), '1.001');
  });
}
