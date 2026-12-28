import '../models/transaction_record.dart';

/// What two descriptions must share to count as the same name: case and extra
/// spaces do not matter.
String nameKey(String description) =>
    description.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Totals for a set of transactions: a category, a name, or a search.
class SpendStats {
  SpendStats(Iterable<TransactionRecord> transactions)
      : transactions = transactions.toList()
          ..sort((a, b) => b.date.compareTo(a.date));

  /// Newest first.
  final List<TransactionRecord> transactions;

  int get count => transactions.length;
  double get total => transactions.fold(0, (sum, t) => sum + t.amount);

  late final List<double> _amounts = [for (final t in transactions) t.amount]
    ..sort();

  double get smallest => _amounts.isEmpty ? 0 : _amounts.first;
  double get biggest => _amounts.isEmpty ? 0 : _amounts.last;

  /// The median, so that one large payment does not move it.
  double get usual {
    if (_amounts.isEmpty) return 0;
    final mid = _amounts.length ~/ 2;
    return _amounts.length.isOdd
        ? _amounts[mid]
        : (_amounts[mid - 1] + _amounts[mid]) / 2;
  }

  /// 1 for Monday to 7 for Sunday; null when there is nothing.
  int? get commonWeekday {
    final counts = <int, int>{};
    for (final t in transactions) {
      counts[t.date.weekday] = (counts[t.date.weekday] ?? 0) + 1;
    }
    if (counts.isEmpty) return null;
    return counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  /// Keyed by the first day of each month.
  late final Map<DateTime, SpendStats> months = () {
    final groups = <DateTime, List<TransactionRecord>>{};
    for (final t in transactions) {
      (groups[DateTime(t.date.year, t.date.month)] ??= []).add(t);
    }
    return groups.map((month, list) => MapEntry(month, SpendStats(list)));
  }();

  /// Keyed by midnight of each day.
  late final Map<DateTime, SpendStats> days = () {
    final groups = <DateTime, List<TransactionRecord>>{};
    for (final t in transactions) {
      (groups[DateTime(t.date.year, t.date.month, t.date.day)] ??= []).add(t);
    }
    return groups.map((day, list) => MapEntry(day, SpendStats(list)));
  }();

  /// One entry for each description used, most money first. Transactions
  /// without a description belong to none.
  List<NameGroup> names() {
    final groups = <String, List<TransactionRecord>>{};
    for (final t in transactions) {
      final key = nameKey(t.description);
      if (key.isNotEmpty) (groups[key] ??= []).add(t);
    }
    return [
      for (final list in groups.values)
        // Shown as it was last written.
        NameGroup(list.first.description.trim(), SpendStats(list)),
    ]..sort((a, b) => b.stats.total.compareTo(a.stats.total));
  }
}

class NameGroup {
  NameGroup(this.name, this.stats);

  final String name;
  final SpendStats stats;
}

/// Past descriptions that contain what has been typed, most used first.
List<String> suggestNames(
    Iterable<TransactionRecord> transactions, String typed,
    {int limit = 5}) {
  final wanted = nameKey(typed);
  if (wanted.isEmpty) return const [];
  final found = [
    for (final group in SpendStats(transactions).names())
      if (nameKey(group.name).contains(wanted) && nameKey(group.name) != wanted)
        group,
  ]..sort((a, b) => b.stats.count.compareTo(a.stats.count));
  return [for (final group in found.take(limit)) group.name];
}
