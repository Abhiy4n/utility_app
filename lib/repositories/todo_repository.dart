import 'package:drift/drift.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../database/constants.dart';
import '../database/seeds.dart';
import '../models/todo.dart';

class TodoRepository {
  TodoRepository(this._db);

  final AppDatabase _db;
  final _uuid = const Uuid();

  Stream<List<TodoRecord>> watchForTab(
    int tabIndex, {
    String userId = localUserId,
  }) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrowStart = todayStart.add(const Duration(days: 1));

    final query = _db.select(_db.todos)
      ..where((t) {
        final owned = t.userId.equals(userId);
        return switch (tabIndex) {
          0 => owned &
              t.isCompleted.equals(false) &
              (t.dueAt.isNull() |
                  (t.dueAt.isSmallerThanValue(tomorrowStart) &
                      t.dueAt.isBiggerOrEqualValue(todayStart))),
          1 => owned &
              t.isCompleted.equals(false) &
              t.dueAt.isBiggerOrEqualValue(tomorrowStart),
          _ => owned & t.isCompleted.equals(true),
        };
      });

    if (tabIndex == 2) {
      query.orderBy([(t) => OrderingTerm.desc(t.completedAt)]);
    } else {
      query.orderBy([(t) => OrderingTerm.asc(t.dueAt)]);
    }

    return query.watch().map(
          (rows) => rows
              .map(
                (row) => TodoRecord(
                  id: row.id,
                  title: row.title,
                  description: row.description,
                  priority: row.priority,
                  dueAt: row.dueAt,
                  isCompleted: row.isCompleted,
                  iconKey: row.iconKey,
                ),
              )
              .toList(),
        );
  }

  Future<void> toggleCompleted(String id) async {
    final row = await (_db.select(_db.todos)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return;

    final now = DateTime.now();
    final completed = !row.isCompleted;
    await (_db.update(_db.todos)..where((t) => t.id.equals(id))).write(
      TodosCompanion(
        isCompleted: Value(completed),
        completedAt: Value(completed ? now : null),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> insert({
    required String title,
    required String description,
    required String priority,
    DateTime? dueAt,
    String? iconKey,
    String userId = localUserId,
  }) async {
    final now = DateTime.now();
    await _db.into(_db.todos).insert(
          TodosCompanion.insert(
            id: _uuid.v4(),
            userId: userId,
            title: title,
            description: Value(description),
            priority: priority,
            dueAt: Value(dueAt ?? now),
            iconKey: Value(iconKey ?? iconKeyFromIcon(Icons.task_alt_rounded)),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }
}
