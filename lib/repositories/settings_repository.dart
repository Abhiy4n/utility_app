import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/constants.dart';

class UserProfile {
  const UserProfile({
    required this.displayName,
    required this.email,
  });

  final String displayName;
  final String? email;
}

class SettingsData {
  const SettingsData({
    required this.darkMode,
    required this.budgetAlerts,
    required this.transactionReminders,
    required this.weeklyReport,
    required this.currencyCode,
  });

  final bool darkMode;
  final bool budgetAlerts;
  final bool transactionReminders;
  final bool weeklyReport;
  final String currencyCode;

  SettingsData copyWith({
    bool? darkMode,
    bool? budgetAlerts,
    bool? transactionReminders,
    bool? weeklyReport,
    String? currencyCode,
  }) {
    return SettingsData(
      darkMode: darkMode ?? this.darkMode,
      budgetAlerts: budgetAlerts ?? this.budgetAlerts,
      transactionReminders: transactionReminders ?? this.transactionReminders,
      weeklyReport: weeklyReport ?? this.weeklyReport,
      currencyCode: currencyCode ?? this.currencyCode,
    );
  }
}

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Stream<UserProfile> watchProfile({String userId = localUserId}) {
    final query = _db.select(_db.users)..where((u) => u.id.equals(userId));
    return query.watchSingle().map(
          (row) => UserProfile(
            displayName: row.displayName,
            email: row.email,
          ),
        );
  }

  Stream<SettingsData> watchSettings({String userId = localUserId}) {
    final query = _db.select(_db.userSettings)
      ..where((s) => s.userId.equals(userId));
    return query.watchSingle().map(
          (row) => SettingsData(
            darkMode: row.darkMode,
            budgetAlerts: row.budgetAlerts,
            transactionReminders: row.transactionReminders,
            weeklyReport: row.weeklyReport,
            currencyCode: row.currencyCode,
          ),
        );
  }

  Future<void> updateProfile({
    required String displayName,
    String? email,
    String userId = localUserId,
  }) async {
    await (_db.update(_db.users)..where((u) => u.id.equals(userId))).write(
      UsersCompanion(
        displayName: Value(displayName),
        email: Value(email),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> updateSettings(
    SettingsData data, {
    String userId = localUserId,
  }) async {
    await _db.transaction(() async {
      await (_db.update(_db.userSettings)..where((s) => s.userId.equals(userId)))
          .write(
        UserSettingsCompanion(
          darkMode: Value(data.darkMode),
          budgetAlerts: Value(data.budgetAlerts),
          transactionReminders: Value(data.transactionReminders),
          weeklyReport: Value(data.weeklyReport),
          currencyCode: Value(data.currencyCode),
          updatedAt: Value(DateTime.now()),
        ),
      );
      await (_db.update(_db.budgets)..where((b) => b.userId.equals(userId)))
          .write(BudgetsCompanion(currencyCode: Value(data.currencyCode)));
      await (_db.update(_db.transactions)..where((t) => t.userId.equals(userId)))
          .write(TransactionsCompanion(currencyCode: Value(data.currencyCode)));
    });
  }
}
