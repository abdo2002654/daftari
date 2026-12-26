enum LedgerType {
  payable,
  receivable;

  String get databaseName => name;

  static LedgerType fromDatabaseName(String value) {
    return LedgerType.values.firstWhere(
      (ledger) => ledger.databaseName == value,
      orElse: () => LedgerType.payable,
    );
  }
}
