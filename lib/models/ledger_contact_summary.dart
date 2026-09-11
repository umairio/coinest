import 'transaction_record.dart';

/// Aggregated debt standing with one contact.
class LedgerContactSummary {
  final String contact;

  /// Positive = contact owes the user money.
  /// Negative = the user owes the contact money.
  final double netReceivable;
  final List<TransactionRecord> transactions;

  const LedgerContactSummary({
    required this.contact,
    required this.netReceivable,
    required this.transactions,
  });
}
