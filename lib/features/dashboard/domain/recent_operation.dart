class RecentOperation {
  const RecentOperation({
    required this.id,
    required this.merchantName,
    required this.amount,
    required this.isDebt,
    required this.description,
    required this.createdAt,
    required this.transactionDate,
  });

  final int id;
  final String merchantName;
  final int amount;
  final bool isDebt;
  final String? description;
  final String createdAt;
  final String transactionDate;
}
