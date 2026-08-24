class MonthlyData {
  final DateTime date;
  final double income;
  final double expenses;
  final double remaining;
  final Map<String, double> categoryTotals;

  MonthlyData({
    required this.date,
    required this.income,
    required this.expenses,
    required this.remaining,
    required this.categoryTotals,
  });
}
