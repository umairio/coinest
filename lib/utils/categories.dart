/// Built-in category seed lists, derived from the user's real transaction
/// history. Users can still add their own via the "+" button in
/// AddTransactionPage; those are persisted separately (see
/// [customExpenseCategoriesKey] / [customIncomeCategoriesKey]).
class Categories {
  static const List<String> expense = [
    'Food',
    'Home',
    'Fuel',
    'Leisure',
    'Personal',
    'Electronics',
    'Bike',
    'Sadqa',
    'Mobile',
    'Utilities',
    'Cloths',
    'Travel',
    'Meds',
    'Flavor',
    'Debt Given',
    'Debt Paid',
    'Abu G',
    'Education',
    'Other',
  ];

  static const List<String> income = [
    'Salary',
    'Debt back',
    'Debt taken',
    'Home',
    'Eidi',
    'Abu G',
    'Other',
  ];

  static const String customExpenseCategoriesKey = 'custom_expense_categories';
  static const String customIncomeCategoriesKey = 'custom_income_categories';
}
