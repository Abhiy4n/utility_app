import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../models/transaction.dart';
import '../models/todo.dart';
import '../repositories/budget_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/todo_repository.dart';
import '../repositories/transaction_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('Database must be overridden at startup');
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository(ref.watch(databaseProvider));
});

final todoRepositoryProvider = Provider<TodoRepository>((ref) {
  return TodoRepository(ref.watch(databaseProvider));
});

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  return BudgetRepository(ref.watch(databaseProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(databaseProvider));
});

final transactionsProvider = StreamProvider<List<TransactionWithCategory>>((ref) {
  return ref.watch(transactionRepositoryProvider).watchAll();
});

final walletSummaryProvider = StreamProvider<WalletSummary>((ref) {
  return ref.watch(transactionRepositoryProvider).watchSummary();
});

final activeBudgetProvider = StreamProvider<double>((ref) {
  return ref.watch(budgetRepositoryProvider).watchActiveBudgetAmount();
});

final userProfileProvider = StreamProvider<UserProfile>((ref) {
  return ref.watch(settingsRepositoryProvider).watchProfile();
});

final settingsDataProvider = StreamProvider<SettingsData>((ref) {
  return ref.watch(settingsRepositoryProvider).watchSettings();
});

final currencyCodeProvider = Provider<String>((ref) {
  return ref.watch(settingsDataProvider).valueOrNull?.currencyCode ?? 'USD';
});

final todoTabProvider =
    StreamProvider.family<List<TodoRecord>, int>((ref, tabIndex) {
  return ref.watch(todoRepositoryProvider).watchForTab(tabIndex);
});
