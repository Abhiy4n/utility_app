import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../database/constants.dart';
import '../models/transaction.dart';

class TransactionRepository {
  TransactionRepository(this._db);

  final AppDatabase _db;
  final _uuid = const Uuid();

  Stream<List<TransactionWithCategory>> watchAll({String userId = localUserId}) {
    final query = _db.select(_db.transactions).join([
      innerJoin(
        _db.categories,
        _db.categories.id.equalsExp(_db.transactions.categoryId),
      ),
    ])
      ..where(_db.transactions.userId.equals(userId))
      ..orderBy([
        OrderingTerm.desc(_db.transactions.occurredAt),
      ]);

    return query.watch().map(_mapRows);
  }

  Stream<WalletSummary> watchSummary({String userId = localUserId}) {
    return watchAll(userId: userId).map((items) {
      var income = 0.0;
      var spent = 0.0;
      var balanceAdjustments = 0.0;

      for (final item in items) {
        switch (item.type) {
          case 'income':
            income += item.amount;
          case 'expense':
            spent += item.amount;
          case 'balance':
            balanceAdjustments += item.amount;
        }
      }

      return WalletSummary(
        balance: income + balanceAdjustments - spent,
        income: income,
        spent: spent,
      );
    });
  }

  Future<void> insert({
    required String title,
    required String categorySlug,
    required double amount,
    required String type,
    String? note,
    DateTime? occurredAt,
    String userId = localUserId,
  }) async {
    final category = await (_db.select(_db.categories)
          ..where((c) => c.slug.equals(categorySlug)))
        .getSingleOrNull();
    if (category == null) {
      throw StateError('Unknown category slug: $categorySlug');
    }

    final budget = await (_db.select(_db.budgets)
          ..where((b) => b.userId.equals(userId) & b.isActive.equals(true)))
        .getSingleOrNull();

    final now = DateTime.now();
    final settings = await (_db.select(_db.userSettings)
          ..where((s) => s.userId.equals(userId)))
        .getSingleOrNull();

    await _db.into(_db.transactions).insert(
          TransactionsCompanion.insert(
            id: _uuid.v4(),
            userId: userId,
            categoryId: category.id,
            budgetId: Value(budget?.id),
            type: type,
            title: title,
            amount: amount,
            currencyCode: settings?.currencyCode ?? 'USD',
            note: Value(note),
            occurredAt: occurredAt ?? now,
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  List<TransactionWithCategory> _mapRows(List<TypedResult> rows) {
    return rows.map((row) {
      final txn = row.readTable(_db.transactions);
      final category = row.readTable(_db.categories);
      return TransactionWithCategory(
        id: txn.id,
        title: txn.title,
        amount: txn.amount,
        type: txn.type,
        note: txn.note,
        occurredAt: txn.occurredAt,
        categorySlug: category.slug,
        categoryName: category.name,
        iconKey: category.iconKey,
        colorHex: category.colorHex,
      );
    }).toList();
  }
}
