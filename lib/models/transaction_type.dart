enum TransactionType {
  expense,
  income;

  String get dbValue => name;

  String get label => this == TransactionType.expense ? 'Expense' : 'Income';

  static TransactionType fromDbValue(String value) {
    return TransactionType.values.firstWhere(
      (t) => t.dbValue == value,
      orElse: () => TransactionType.expense,
    );
  }
}
