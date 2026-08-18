import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/constants.dart';

class BudgetRepository {
  BudgetRepository(this._db);

  final AppDatabase _db;

  Stream<double> watchActiveBudgetAmount({String userId = localUserId}) {
    final query = _db.select(_db.budgets)
      ..where((b) => b.userId.equals(userId) & b.isActive.equals(true))
      ..limit(1);

    return query.watchSingleOrNull().map((row) => row?.amount ?? 0);
  }

  Future<void> updateActiveBudgetAmount(
    double amount, {
    String userId = localUserId,
  }) async {
    final budget = await (_db.select(_db.budgets)
          ..where((b) => b.userId.equals(userId) & b.isActive.equals(true)))
        .getSingleOrNull();

    if (budget == null) return;

    await (_db.update(_db.budgets)..where((b) => b.id.equals(budget.id))).write(
      BudgetsCompanion(amount: Value(amount)),
    );
  }
}
