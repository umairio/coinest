/// A named holding place for money (bank account, mobile wallet, cash vault)
/// whose balance is entered manually by the user rather than derived from
/// the transaction log. "Cash in Hand" is deliberately not one of these —
/// it's computed elsewhere as total net worth minus these balances.
class Wallet {
  final String id;
  final String name;
  final double balance;
  final int sortOrder;

  Wallet({
    required this.id,
    required this.name,
    required this.balance,
    required this.sortOrder,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'balance': balance,
      'sort_order': sortOrder,
    };
  }

  factory Wallet.fromMap(Map<String, dynamic> map) {
    return Wallet(
      id: map['id'] as String,
      name: map['name'] as String,
      balance: (map['balance'] as num).toDouble(),
      sortOrder: map['sort_order'] as int,
    );
  }

  Wallet copyWith({double? balance}) {
    return Wallet(
      id: id,
      name: name,
      balance: balance ?? this.balance,
      sortOrder: sortOrder,
    );
  }
}
