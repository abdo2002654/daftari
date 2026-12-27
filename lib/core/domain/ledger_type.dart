enum LedgerType {
  payable,
  receivable;

  String get databaseName => name;

  static LedgerType? tryFromDatabaseName(String? value) => switch (value) {
    'payable' => LedgerType.payable,
    'receivable' => LedgerType.receivable,
    _ => null,
  };

  static LedgerType fromDatabaseName(String value) {
    return LedgerType.values.firstWhere(
      (ledger) => ledger.databaseName == value,
      orElse: () => LedgerType.payable,
    );
  }
}
