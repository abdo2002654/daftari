class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.createdAt,
    required this.transactionDate,
    required this.amount,
    required this.isDebt,
  });

  final int id;
  final String createdAt;
  final String transactionDate;
  final int amount;
  final bool isDebt;
}

class LedgerPosition {
  const LedgerPosition({required this.entry, required this.runningBalance});

  final LedgerEntry entry;
  final int runningBalance;
}

abstract final class LedgerCalculator {
  static int balance(List<LedgerEntry> entries) {
    return entries.fold<int>(
      0,
      (balance, entry) =>
          balance + (entry.isDebt ? entry.amount : -entry.amount),
    );
  }

  static List<LedgerPosition> timeline(List<LedgerEntry> entries) {
    return chronologicalTimeline(entries).reversed.toList(growable: false);
  }

  static List<LedgerPosition> chronologicalTimeline(List<LedgerEntry> entries) {
    final ordered = [...entries]
      ..sort((left, right) {
        final dateComparison = left.transactionDate.compareTo(
          right.transactionDate,
        );
        if (dateComparison != 0) return dateComparison;
        final createdComparison = left.createdAt.compareTo(right.createdAt);
        if (createdComparison != 0) return createdComparison;
        final idComparison = left.id.compareTo(right.id);
        if (idComparison != 0) return idComparison;
        if (left.isDebt == right.isDebt) return 0;
        return left.isDebt ? -1 : 1;
      });

    var runningBalance = 0;
    final chronologicalPositions = ordered
        .map((entry) {
          runningBalance += entry.isDebt ? entry.amount : -entry.amount;
          return LedgerPosition(entry: entry, runningBalance: runningBalance);
        })
        .toList(growable: false);
    return chronologicalPositions;
  }

  static Set<int> settlingPaymentIds(List<LedgerEntry> entries) {
    return {
      for (final position in chronologicalTimeline(entries))
        if (!position.entry.isDebt && position.runningBalance == 0)
          position.entry.id,
    };
  }

  static String accountStatus(int balance) {
    if (balance > 0) return 'due';
    if (balance < 0) return 'credit';
    return 'settled';
  }
}
