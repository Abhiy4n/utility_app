class WalletSummary {
  const WalletSummary({
    required this.balance,
    required this.income,
    required this.spent,
  });

  final double balance;
  final double income;
  final double spent;

  static const empty = WalletSummary(balance: 0, income: 0, spent: 0);
}

class TransactionWithCategory {
  const TransactionWithCategory({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.note,
    required this.occurredAt,
    required this.categorySlug,
    required this.categoryName,
    required this.iconKey,
    required this.colorHex,
  });

  final String id;
  final String title;
  final double amount;
  final String type;
  final String? note;
  final DateTime occurredAt;
  final String categorySlug;
  final String categoryName;
  final String iconKey;
  final String colorHex;

  bool get isExpense => type == 'expense';
  bool get isIncome => type == 'income';
  bool get isBalance => type == 'balance';
}
