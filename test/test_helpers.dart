import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finance_tracker/database/app_database.dart';
import 'package:finance_tracker/lock/app_lock.dart';
import 'package:finance_tracker/main.dart';
import 'package:finance_tracker/providers/database_providers.dart';

Future<AppDatabase> createTestDatabase() async {
  final db = AppDatabase(NativeDatabase.memory());
  await db.ensureBootstrapped();
  return db;
}

Future<AppDatabase> pumpFinanceTrackerApp(WidgetTester tester) async {
  AppLock.skipLoad = true;
  final db = await createTestDatabase();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: const FinanceTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();

  addTearDown(() async {
    await db.close();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.idle();
    for (var i = 0; i < 8; i++) {
      await tester.pump(Duration.zero);
    }
  });

  return db;
}
