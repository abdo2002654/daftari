import '../../../core/utils/merchant_normalizer.dart';
import '../../../core/utils/money.dart';

const maximumDebtItemCount = 50;
const maximumDebtItemQuantityMilli = 1000000000;
const maximumDebtItemUnitPrice = 1000000000000;
const maximumDebtItemTotal = 999999999999999;

class DebtItemInput {
  const DebtItemInput({
    required this.name,
    required this.quantityMilli,
    required this.unitPrice,
  });

  final String name;
  final int quantityMilli;
  final int unitPrice;

  String get normalizedName => MerchantNormalizer.normalize(name);

  int get lineTotal => DebtItemCalculator.lineTotal(quantityMilli, unitPrice);
}

class DebtItemSuggestion {
  const DebtItemSuggestion({required this.name, required this.unitPrice});

  final String name;
  final int unitPrice;
}

abstract final class DebtItemCalculator {
  static int? parseQuantityMilli(String value) {
    final normalized = Money.normalizeDigits(value.trim())
        .replaceAll('٫', '.')
        .replaceAll(',', '.');
    if (!RegExp(r'^\d+(?:\.\d{1,3})?$').hasMatch(normalized)) return null;

    final parts = normalized.split('.');
    final whole = int.tryParse(parts.first);
    if (whole == null || whole > 1000000) return null;
    final fractional = parts.length == 1
        ? 0
        : int.parse(parts.last.padRight(3, '0'));
    final quantityMilli = whole * 1000 + fractional;
    if (quantityMilli <= 0 ||
        quantityMilli > maximumDebtItemQuantityMilli) {
      return null;
    }
    return quantityMilli;
  }

  static int? parseUnitPrice(String value) {
    final price = Money.parse(value);
    if (price == null || price < 1 || price > maximumDebtItemUnitPrice) {
      return null;
    }
    return price;
  }

  static int lineTotal(int quantityMilli, int unitPrice) {
    if (quantityMilli <= 0 ||
        quantityMilli > maximumDebtItemQuantityMilli ||
        unitPrice < 1 ||
        unitPrice > maximumDebtItemUnitPrice) {
      throw ArgumentError('Invalid debt item quantity or unit price');
    }
    final product = BigInt.from(quantityMilli) * BigInt.from(unitPrice);
    final result = (product + BigInt.from(500)) ~/ BigInt.from(1000);
    if (result < BigInt.one ||
        result > BigInt.from(maximumDebtItemTotal)) {
      throw ArgumentError('Debt item total is outside the supported range');
    }
    return result.toInt();
  }

  static int total(List<DebtItemInput> items) {
    if (items.length > maximumDebtItemCount) {
      throw ArgumentError.value(items.length, 'items');
    }
    var sum = 0;
    for (final item in items) {
      final name = item.name.trim();
      if (name.isEmpty || name.runes.length > 60 || item.normalizedName.isEmpty) {
        throw ArgumentError.value(item.name, 'name');
      }
      final line = lineTotal(item.quantityMilli, item.unitPrice);
      if (sum > maximumDebtItemTotal - line) {
        throw ArgumentError('Debt item total is outside the supported range');
      }
      sum += line;
    }
    return sum;
  }

  static String formatQuantity(int quantityMilli) {
    if (quantityMilli <= 0 ||
        quantityMilli > maximumDebtItemQuantityMilli) {
      throw ArgumentError.value(quantityMilli, 'quantityMilli');
    }
    final whole = quantityMilli ~/ 1000;
    final fractional = quantityMilli % 1000;
    if (fractional == 0) return '$whole';
    final decimals = fractional.toString().padLeft(3, '0').replaceFirst(
      RegExp(r'0+$'),
      '',
    );
    return '$whole.$decimals';
  }
}
