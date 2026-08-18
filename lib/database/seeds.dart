import 'package:drift/drift.dart';
import 'package:flutter/material.dart';

import 'app_database.dart';
import 'constants.dart';

class CategorySeed {
  const CategorySeed({
    required this.id,
    required this.slug,
    required this.name,
    required this.type,
    required this.icon,
    required this.colorHex,
    required this.sortOrder,
  });

  final String id;
  final String slug;
  final String name;
  final String type;
  final IconData icon;
  final String colorHex;
  final int sortOrder;
}

const systemCategories = [
  CategorySeed(
    id: 'sys-food',
    slug: 'food',
    name: 'Food',
    type: 'expense',
    icon: Icons.restaurant_rounded,
    colorHex: '#BA1A1A',
    sortOrder: 0,
  ),
  CategorySeed(
    id: 'sys-home_bills',
    slug: 'home_bills',
    name: 'Home bills',
    type: 'expense',
    icon: Icons.home_rounded,
    colorHex: '#725C00',
    sortOrder: 1,
  ),
  CategorySeed(
    id: 'sys-fun',
    slug: 'fun',
    name: 'Fun',
    type: 'expense',
    icon: Icons.celebration_rounded,
    colorHex: '#8A3DB8',
    sortOrder: 2,
  ),
  CategorySeed(
    id: 'sys-transport',
    slug: 'transport',
    name: 'Transport',
    type: 'expense',
    icon: Icons.directions_car_rounded,
    colorHex: '#00639A',
    sortOrder: 3,
  ),
  CategorySeed(
    id: 'sys-health',
    slug: 'health',
    name: 'Health',
    type: 'expense',
    icon: Icons.favorite_rounded,
    colorHex: '#C42B5A',
    sortOrder: 4,
  ),
  CategorySeed(
    id: 'sys-shopping',
    slug: 'shopping',
    name: 'Shopping',
    type: 'expense',
    icon: Icons.shopping_bag_rounded,
    colorHex: '#68548E',
    sortOrder: 5,
  ),
  CategorySeed(
    id: 'sys-salary',
    slug: 'salary',
    name: 'Salary',
    type: 'income',
    icon: Icons.payments_rounded,
    colorHex: '#007A55',
    sortOrder: 6,
  ),
  CategorySeed(
    id: 'sys-freelance',
    slug: 'freelance',
    name: 'Freelance',
    type: 'income',
    icon: Icons.laptop_mac_rounded,
    colorHex: '#00639A',
    sortOrder: 7,
  ),
  CategorySeed(
    id: 'sys-gift',
    slug: 'gift',
    name: 'Gift',
    type: 'income',
    icon: Icons.card_giftcard_rounded,
    colorHex: '#8A3DB8',
    sortOrder: 8,
  ),
  CategorySeed(
    id: 'sys-cash',
    slug: 'cash',
    name: 'Cash',
    type: 'balance',
    icon: Icons.account_balance_wallet_rounded,
    colorHex: '#007A55',
    sortOrder: 9,
  ),
  CategorySeed(
    id: 'sys-transfer',
    slug: 'transfer',
    name: 'Transfer',
    type: 'balance',
    icon: Icons.swap_horiz_rounded,
    colorHex: '#2036BD',
    sortOrder: 10,
  ),
  CategorySeed(
    id: 'sys-other',
    slug: 'other',
    name: 'Other',
    type: 'expense',
    icon: Icons.more_horiz_rounded,
    colorHex: '#60616D',
    sortOrder: 11,
  ),
];

String iconKeyFromIcon(IconData icon) => icon.codePoint.toString();

IconData iconFromKey(String? key, {IconData fallback = Icons.circle_outlined}) {
  if (key == null) return fallback;
  final codePoint = int.tryParse(key);
  if (codePoint == null) return fallback;
  return IconData(codePoint, fontFamily: 'MaterialIcons');
}

Future<void> seedDatabase(AppDatabase db) async {
  final now = DateTime.now();

  await db.into(db.users).insert(
        UsersCompanion.insert(
          id: localUserId,
          email: const Value(null),
          displayName: '',
          createdAt: now,
          updatedAt: now,
        ),
        mode: InsertMode.insertOrIgnore,
      );

  await (db.update(db.users)..where(
        (u) =>
            u.id.equals(localUserId) &
            (u.displayName.equals('Jessica') |
                u.email.equals('jessica@email.com')),
      ))
      .write(
        UsersCompanion(
          displayName: const Value(''),
          email: const Value(null),
          updatedAt: Value(now),
        ),
      );

  for (final category in systemCategories) {
    await db.into(db.categories).insert(
          CategoriesCompanion.insert(
            id: category.id,
            userId: const Value(null),
            name: category.name,
            slug: category.slug,
            type: category.type,
            iconKey: iconKeyFromIcon(category.icon),
            colorHex: category.colorHex,
            isSystem: const Value(true),
            sortOrder: Value(category.sortOrder),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  final existingBudget = await (db.select(db.budgets)
        ..where((b) => b.userId.equals(localUserId)))
      .getSingleOrNull();

  if (existingBudget == null) {
    final monthStart = DateTime(now.year, now.month, 1);
    await db.into(db.budgets).insert(
          BudgetsCompanion.insert(
            id: 'budget-monthly',
            userId: localUserId,
            name: 'Monthly',
            amount: 0,
            currencyCode: 'USD',
            startsOn: monthStart,
            createdAt: now,
          ),
        );
  }

  await db.into(db.userSettings).insert(
        UserSettingsCompanion.insert(
          userId: localUserId,
          updatedAt: now,
        ),
        mode: InsertMode.insertOrIgnore,
      );
}

Future<void> wipeUserContent(AppDatabase db) async {
  await db.delete(db.transactions).go();
  await db.delete(db.todos).go();
  await db.update(db.budgets).write(const BudgetsCompanion(amount: Value(0)));
}

Future<String?> categoryIdForSlug(AppDatabase db, String slug) async {
  final row = await (db.select(db.categories)
        ..where((c) => c.slug.equals(slug)))
      .getSingleOrNull();
  return row?.id;
}
