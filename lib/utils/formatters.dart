import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/constants.dart';
import '../staticdemo/wallet.dart';

String formatTransactionDate(DateTime dateTime) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final date = DateTime(dateTime.year, dateTime.month, dateTime.day);
  final yesterday = today.subtract(const Duration(days: 1));

  if (date == today) {
    return 'Today, ${DateFormat.jm().format(dateTime)}';
  }
  if (date == yesterday) {
    return 'Yesterday';
  }
  return DateFormat('MMM d, yyyy').format(dateTime);
}

String formatTodoTiming(DateTime? dueAt) {
  if (dueAt == null) return 'Any time';

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final dueDate = DateTime(dueAt.year, dueAt.month, dueAt.day);

  if (dueDate == today) {
    if (dueAt.hour == 0 && dueAt.minute == 0) {
      return 'Due today';
    }
    return 'Due today, ${DateFormat.jm().format(dueAt)}';
  }

  if (dueDate == today.add(const Duration(days: 1))) {
    return 'Due tomorrow';
  }

  return 'Due ${DateFormat('MMM d').format(dueAt)}';
}

String formatMoney(
  double amount, {
  bool signed = false,
  String currencyCode = 'USD',
}) {
  final formatted = NumberFormat.currency(
    symbol: currencySymbolFromCode(currencyCode),
    decimalDigits: 2,
  ).format(amount.abs());
  if (!signed) return formatted;
  if (amount == 0) return formatted;
  return amount > 0 ? '+$formatted' : '-$formatted';
}

Color? colorFromHex(String hex) {
  final value = hex.replaceFirst('#', '');
  if (value.length != 6) return null;
  return Color(int.parse('FF$value', radix: 16));
}

String walletCategorySlug(String enumName) {
  return switch (enumName) {
    'homeBills' => 'home_bills',
    _ => enumName
        .replaceAllMapped(
          RegExp(r'[A-Z]'),
          (match) => '_${match.group(0)!.toLowerCase()}',
        )
        .replaceFirst(RegExp(r'^_'), ''),
  };
}

WalletCategory? walletCategoryFromSlug(String slug) {
  for (final category in WalletCategory.values) {
    if (walletCategorySlug(category.name) == slug) {
      return category;
    }
  }
  return null;
}
