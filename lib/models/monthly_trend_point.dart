/// One calendar month's net savings and running cumulative balance
/// (all-time net worth as of the end of that month), used by the
/// Quarterly/Yearly/All-Time report trend charts.
class MonthlyTrendPoint {
  final DateTime month;
  final String label;
  final double netSavings;
  final double cumulativeBalance;

  const MonthlyTrendPoint({
    required this.month,
    required this.label,
    required this.netSavings,
    required this.cumulativeBalance,
  });
}
