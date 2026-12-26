import 'ledger_type.dart';

class LedgerMismatchException implements Exception {
  const LedgerMismatchException({
    required this.recordType,
    required this.recordId,
    required this.expectedLedger,
  });

  final String recordType;
  final int recordId;
  final LedgerType expectedLedger;

  @override
  String toString() =>
      'Ledger mismatch for $recordType $recordId in ${expectedLedger.name}';
}
