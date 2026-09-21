/// A named holding place for money (bank account, mobile wallet, cash vault)
/// whose balance is entered manually by the user rather than derived from
/// the transaction log. "Cash in Hand" is deliberately not one of these —
/// it's computed elsewhere as total net worth minus these balances.
class Wallet {
  final String id;
  final String name;
  final double balance;
  final int sortOrder;
  final String iconKey;
  final int colorValue;

  Wallet({
    required this.id,
    required this.name,
    required this.balance,
    required this.sortOrder,
    this.iconKey = 'account_balance_wallet',
    this.colorValue = 0xFF00BFA5,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'balance': balance,
      'sort_order': sortOrder,
      'icon_key': iconKey,
      'color_value': colorValue,
    };
  }

  factory Wallet.fromMap(Map<String, dynamic> map) {
    return Wallet(
      id: map['id'] as String,
      name: map['name'] as String,
      balance: (map['balance'] as num).toDouble(),
      sortOrder: map['sort_order'] as int,
      iconKey: map['icon_key'] as String? ?? 'account_balance_wallet',
      colorValue: map['color_value'] as int? ?? 0xFF00BFA5,
    );
  }

  Wallet copyWith({
    String? name,
    double? balance,
    int? sortOrder,
    String? iconKey,
    int? colorValue,
  }) {
    return Wallet(
      id: id,
      name: name ?? this.name,
      balance: balance ?? this.balance,
      sortOrder: sortOrder ?? this.sortOrder,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
    );
  }
}
