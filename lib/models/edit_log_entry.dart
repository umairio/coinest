import 'transaction_record.dart';

enum EditAction {
  added('Added'),
  edited('Edited'),
  deleted('Deleted');

  const EditAction(this.label);
  final String label;
}

/// One change the user made: the transaction before and after it.
class EditLogEntry {
  const EditLogEntry({
    required this.id,
    required this.at,
    this.before,
    this.after,
    this.undone = false,
  });

  final String id;
  final DateTime at;
  final TransactionRecord? before;
  final TransactionRecord? after;
  final bool undone;

  EditAction get action => before == null
      ? EditAction.added
      : after == null
          ? EditAction.deleted
          : EditAction.edited;

  /// The transaction this entry is about.
  TransactionRecord get subject => (after ?? before)!;

  EditLogEntry asUndone() =>
      EditLogEntry(id: id, at: at, before: before, after: after, undone: true);

  Map<String, dynamic> toJson() => {
        'id': id,
        'at': at.toIso8601String(),
        'before': before?.toMap(),
        'after': after?.toMap(),
        'undone': undone,
      };

  factory EditLogEntry.fromJson(Map<String, dynamic> json) {
    TransactionRecord? record(Object? map) => map == null
        ? null
        : TransactionRecord.fromMap(Map<String, dynamic>.from(map as Map));
    return EditLogEntry(
      id: json['id'] as String,
      at: DateTime.parse(json['at'] as String),
      before: record(json['before']),
      after: record(json['after']),
      undone: json['undone'] == true,
    );
  }
}
