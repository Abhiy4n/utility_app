import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'constants.dart';
import 'seeds.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Users, Categories, Budgets, Transactions, Todos, UserSettings],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await seedDatabase(this);
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await wipeUserContent(this);
          }
        },
      );

  Future<void> ensureBootstrapped() async {
    final existingUser = await (select(
      users,
    )..where((u) => u.id.equals(localUserId))).getSingleOrNull();
    if (existingUser == null) {
      await seedDatabase(this);
    } else if (existingUser.displayName == 'Jessica' ||
        existingUser.email == 'jessica@email.com') {
      await (update(users)..where((u) => u.id.equals(localUserId))).write(
        UsersCompanion(
          displayName: const Value(''),
          email: const Value(null),
          updatedAt: Value(DateTime.now()),
        ),
      );
    }
  }
}

LazyDatabase openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'finance_tracker.db'));
    return NativeDatabase.createInBackground(file);
  });
}

Future<AppDatabase> createAppDatabase() async {
  final db = AppDatabase(openConnection());
  await db.ensureBootstrapped();
  return db;
}
