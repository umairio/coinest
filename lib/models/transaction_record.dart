import 'transaction_type.dart';

/// A single income or expense entry. Named `TransactionRecord` (not
/// `Transaction`) because `package:sqflite/sqflite.dart` already exports an
/// abstract `Transaction` class for `db.transaction(...)`.
class TransactionRecord {
  final String id;
  final TransactionType type;
  final String category;
  final double amount;
  final DateTime date;
  final String description;
  final String? contact;

  TransactionRecord({
    required this.id,
    required this.type,
    required this.category,
    required this.amount,
    required this.date,
    required this.description,
    this.contact,
  });

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;

  String get formattedAmount => 'Rs. ${amount.toStringAsFixed(0)}';

  String get signedFormattedAmount =>
      '${isIncome ? '+' : '-'}Rs. ${amount.toStringAsFixed(0)}';

  String get formattedDate => '${date.day}/${date.month}/${date.year}';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.dbValue,
      'category': category,
      'amount': amount,
      'date': date.toIso8601String(),
      'description': description,
      'contact': contact,
    };
  }

  factory TransactionRecord.fromMap(Map<String, dynamic> map) {
    return TransactionRecord(
      id: map['id'] as String,
      type: TransactionType.fromDbValue(map['type'] as String),
      category: map['category'] as String,
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      description: map['description'] as String? ?? '',
      contact: map['contact'] as String?,
    );
  }

  TransactionRecord copyWith({
    String? id,
    TransactionType? type,
    String? category,
    double? amount,
    DateTime? date,
    String? description,
    String? contact,
  }) {
    return TransactionRecord(
      id: id ?? this.id,
      type: type ?? this.type,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      description: description ?? this.description,
      contact: contact ?? this.contact,
    );
  }
}
