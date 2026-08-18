import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/constants.dart';
import '../models/transaction.dart';
import '../providers/database_providers.dart';
import '../utils/formatters.dart';
import '../widgets/app_dropdown_field.dart';
import '../widgets/empty_activity.dart';
import '../widgets/form_sheet.dart';

const _primary = Color(0xFF2036BD);
const _green = Color(0xFF007A55);
const _red = Color(0xFFBA1A1A);
const _background = Color(0xFFF8F9FA);
const _text = Color(0xFF191C1D);
const _muted = Color(0xFF60616D);

class WalletHeader extends StatelessWidget {
  const WalletHeader({super.key, required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 72,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.white.withValues(alpha: 0.94),
      titleSpacing: 20,
      title: const Row(
        children: [
          _WalletMark(),
          SizedBox(width: 10),
          Text(
            'Wallet',
            style: TextStyle(
              color: _primary,
              fontSize: 22,
              height: 28 / 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: _Pressable(
            onTap: onAdd,
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: _primary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x302036BD),
                    blurRadius: 12,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: const Icon(Icons.add_rounded, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _WalletMark extends StatelessWidget {
  const _WalletMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: const Color(0xFFE8EBFF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(
        Icons.account_balance_wallet_rounded,
        color: _primary,
        size: 19,
      ),
    );
  }
}

class WalletPage extends ConsumerStatefulWidget {
  const WalletPage({super.key});

  @override
  ConsumerState<WalletPage> createState() => WalletPageState();
}

class WalletPageState extends ConsumerState<WalletPage> {
  Future<void> showAddTransaction() async {
    final transaction = await showModalBottomSheet<WalletTransaction>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _TransactionSheet(
        currencyCode: ref.read(currencyCodeProvider),
      ),
    );

    if (transaction == null || !mounted) return;

    await ref.read(transactionRepositoryProvider).insert(
          title: transaction.title,
          categorySlug: walletCategorySlug(transaction.category.name),
          amount: transaction.amount,
          type: transaction.type.name,
          note: transaction.note,
        );
  }

  Future<void> _showBudgetSheet() async {
    final budgetAsync = ref.read(activeBudgetProvider);
    final currentBudget = budgetAsync.maybeWhen(
      data: (value) => value,
      orElse: () => 0.0,
    );

    final currencyCode =
        ref.read(currencyCodeProvider);

    final budget = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _BudgetSheet(
        currentBudget: currentBudget,
        currencyCode: currencyCode,
      ),
    );

    if (budget != null && mounted) {
      await ref.read(budgetRepositoryProvider).updateActiveBudgetAmount(budget);
    }
  }

  WalletTransaction? _toWalletTransaction(TransactionWithCategory record) {
    final category = walletCategoryFromSlug(record.categorySlug);
    if (category == null) return null;

    TransactionType type;
    try {
      type = TransactionType.values.byName(record.type);
    } catch (_) {
      return null;
    }

    return WalletTransaction(
      title: record.title,
      category: category,
      amount: record.amount,
      type: type,
      note: record.note ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(walletSummaryProvider);
    final budgetAsync = ref.watch(activeBudgetProvider);
    final transactionsAsync = ref.watch(transactionsProvider);

    final summary = summaryAsync.valueOrNull ?? WalletSummary.empty;
    final monthlyBudget = budgetAsync.maybeWhen(
      data: (value) => value,
      orElse: () => 0.0,
    );
    final currencyCode = ref.watch(currencyCodeProvider);
    final records = transactionsAsync.maybeWhen(
      data: (value) => value,
      orElse: () => <TransactionWithCategory>[],
    );
    final transactions = records
        .map(_toWalletTransaction)
        .whereType<WalletTransaction>()
        .toList();

    return ColoredBox(
      color: _background,
      child: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 112),
          children: [
            _BalanceSummary(
              balance: summary.balance,
              income: summary.income,
              expense: summary.spent,
              currencyCode: currencyCode,
            ),
            const SizedBox(height: 18),
            _BudgetCard(
              budget: monthlyBudget,
              spent: summary.spent,
              currencyCode: currencyCode,
              onEdit: _showBudgetSheet,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Recent transactions',
                    style: TextStyle(
                      color: _text,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: showAddTransaction,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(64, 44),
                    foregroundColor: _primary,
                  ),
                  child: const Text('Add new'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (transactions.isEmpty)
              const EmptyActivityState()
            else
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0D000000),
                      blurRadius: 16,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: List.generate(transactions.length, (index) {
                    return _TransactionTile(
                      transaction: transactions[index],
                      currencyCode: currencyCode,
                      showDivider: index != transactions.length - 1,
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BalanceSummary extends StatelessWidget {
  const _BalanceSummary({
    required this.balance,
    required this.income,
    required this.expense,
    required this.currencyCode,
  });

  final double balance;
  final double income;
  final double expense;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF17191D),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Available balance',
            style: TextStyle(
              color: Color(0x99FFFFFF),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            formatMoney(balance, currencyCode: currencyCode),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              height: 40 / 32,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _MoneyStat(
                  icon: Icons.arrow_upward_rounded,
                  label: 'Income',
                  amount: income,
                  color: const Color(0xFF6FFBBE),
                  currencyCode: currencyCode,
                ),
              ),
              Container(width: 1, height: 36, color: const Color(0x24FFFFFF)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 18),
                  child: _MoneyStat(
                    icon: Icons.arrow_downward_rounded,
                    label: 'Expenses',
                    amount: expense,
                    color: const Color(0xFFFF9B90),
                    currencyCode: currencyCode,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MoneyStat extends StatelessWidget {
  const _MoneyStat({
    required this.icon,
    required this.label,
    required this.amount,
    required this.color,
    required this.currencyCode,
  });

  final IconData icon;
  final String label;
  final double amount;
  final Color color;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 19, color: color),
        ),
        const SizedBox(width: 9),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0x99FFFFFF),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                formatMoney(amount, currencyCode: currencyCode),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.budget,
    required this.spent,
    required this.currencyCode,
    required this.onEdit,
  });

  final double budget;
  final double spent;
  final String currencyCode;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final progress = budget <= 0 ? 0.0 : (spent / budget).clamp(0.0, 1.0);
    final remaining = math.max(0, budget - spent).toDouble();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Budget',
                  style: TextStyle(
                    color: _text,
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: onEdit,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 88,
                    minHeight: 40,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8EBFF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Center(
                    child: Text(
                      'Monthly',
                      style: TextStyle(
                        color: _primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: CustomPaint(
                  painter: _BudgetRingPainter(progress: progress),
                  child: Center(
                    child: Text(
                      '${(progress * 100).round()}%',
                      style: const TextStyle(
                        color: _text,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 22),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Remaining',
                      style: TextStyle(color: _muted, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatMoney(remaining, currencyCode: currencyCode),
                      style: const TextStyle(
                        color: _text,
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${formatMoney(spent, currencyCode: currencyCode)} spent of ${formatMoney(budget, currencyCode: currencyCode)}',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                        height: 17 / 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: const Text('Set monthly budget'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _primary,
                side: const BorderSide(color: Color(0xFFD7DAFF)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetRingPainter extends CustomPainter {
  const _BudgetRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 7;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final track = Paint()
      ..color = const Color(0xFFE1E3E4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    final progressPaint = Paint()
      ..color = _green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      bounds,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _BudgetRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.transaction,
    required this.currencyCode,
    required this.showDivider,
  });

  final WalletTransaction transaction;
  final String currencyCode;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final category = transaction.category.style;
    final positive = transaction.type != TransactionType.expense;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: category.color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(category.icon, color: category.color, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _text,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${category.label} · ${transaction.note}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                formatMoney(
                  positive ? transaction.amount : -transaction.amount,
                  signed: true,
                  currencyCode: currencyCode,
                ),
                style: TextStyle(
                  color: positive ? _green : _text,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          const Padding(
            padding: EdgeInsets.only(left: 69, right: 15),
            child: Divider(height: 1, color: Color(0xFFE9EAEB)),
          ),
      ],
    );
  }
}

class _TransactionSheet extends StatefulWidget {
  const _TransactionSheet({required this.currencyCode});

  final String currencyCode;

  @override
  State<_TransactionSheet> createState() => _TransactionSheetState();
}

class _TransactionSheetState extends State<_TransactionSheet> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  TransactionType _type = TransactionType.expense;
  WalletCategory _category = WalletCategory.food;

  List<WalletCategory> get _availableCategories {
    return switch (_type) {
      TransactionType.expense => WalletCategory.expenseCategories,
      TransactionType.income => WalletCategory.incomeCategories,
      TransactionType.balance => WalletCategory.balanceCategories,
    };
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _changeType(TransactionType type) {
    setState(() {
      _type = type;
      _category = _availableCategories.first;
    });
  }

  void _save() {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) return;

    final title = _titleController.text.trim();
    Navigator.pop(
      context,
      WalletTransaction(
        title: title.isEmpty ? _category.style.label : title,
        category: _category,
        amount: amount,
        type: _type,
        note: _noteController.text.trim().isEmpty
            ? 'Added just now'
            : _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormSheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FormSheetHandle(),
          const SizedBox(height: 20),
          const Text(
            'Add to wallet',
            style: TextStyle(
              color: _text,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          _TransactionTypePicker(selected: _type, onChanged: _changeType),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration: _inputDecoration(
              'Amount',
              prefixText: '${currencySymbolFromCode(widget.currencyCode)} ',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            textInputAction: TextInputAction.next,
            decoration: _inputDecoration('Title'),
          ),
          const SizedBox(height: 12),
          AppDropdownField<WalletCategory>(
            label: 'Category',
            value: _category,
            items: _availableCategories,
            onChanged: (category) => setState(() => _category = category),
            itemBuilder: (context, category, selected) {
              return Row(
                children: [
                  Icon(
                    category.style.icon,
                    color: category.style.color,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      category.style.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _text,
                        fontSize: 15,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            decoration: _inputDecoration('Note (optional)'),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: _primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                _type.buttonLabel,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionTypePicker extends StatelessWidget {
  const _TransactionTypePicker({
    required this.selected,
    required this.onChanged,
  });

  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F1F2),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: TransactionType.values.map((type) {
          final isSelected = type == selected;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => onChanged(type),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: isSelected
                      ? const [
                          BoxShadow(
                            color: Color(0x10000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    type.label,
                    style: TextStyle(
                      color: isSelected ? _text : _muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _BudgetSheet extends StatefulWidget {
  const _BudgetSheet({
    required this.currentBudget,
    required this.currencyCode,
  });

  final double currentBudget;
  final String currencyCode;

  @override
  State<_BudgetSheet> createState() => _BudgetSheetState();
}

class _BudgetSheetState extends State<_BudgetSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.currentBudget.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final budget = double.tryParse(_controller.text.trim());
    if (budget != null && budget >= 0) {
      Navigator.pop(context, budget);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormSheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FormSheetHandle(),
          const SizedBox(height: 20),
          const Text(
            'Monthly budget',
            style: TextStyle(
              color: _text,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Set the amount you plan to spend this month.',
            style: TextStyle(color: _muted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            onSubmitted: (_) => _save(),
            decoration: _inputDecoration(
              'Budget amount',
              prefixText: '${currencySymbolFromCode(widget.currencyCode)} ',
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: _primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Save budget',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pressable extends StatefulWidget {
  const _Pressable({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

InputDecoration _inputDecoration(String label, {String? prefixText}) {
  return InputDecoration(
    labelText: label,
    prefixText: prefixText,
    filled: true,
    fillColor: const Color(0xFFF3F4F5),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _primary, width: 1.5),
    ),
  );
}

enum TransactionType {
  expense('Expense', 'Add expense'),
  income('Income', 'Add income'),
  balance('Balance', 'Add balance');

  const TransactionType(this.label, this.buttonLabel);

  final String label;
  final String buttonLabel;
}

enum WalletCategory {
  food,
  homeBills,
  fun,
  transport,
  health,
  shopping,
  salary,
  freelance,
  gift,
  cash,
  transfer,
  other;

  static const expenseCategories = [
    food,
    homeBills,
    fun,
    transport,
    health,
    shopping,
    other,
  ];
  static const incomeCategories = [salary, freelance, gift, other];
  static const balanceCategories = [cash, transfer, other];

  CategoryStyle get style {
    return switch (this) {
      food => const CategoryStyle('Food', Icons.restaurant_rounded, _red),
      homeBills => const CategoryStyle(
        'Home bills',
        Icons.home_rounded,
        Color(0xFF725C00),
      ),
      fun => const CategoryStyle(
        'Fun',
        Icons.celebration_rounded,
        Color(0xFF8A3DB8),
      ),
      transport => const CategoryStyle(
        'Transport',
        Icons.directions_car_rounded,
        Color(0xFF00639A),
      ),
      health => const CategoryStyle(
        'Health',
        Icons.favorite_rounded,
        Color(0xFFC42B5A),
      ),
      shopping => const CategoryStyle(
        'Shopping',
        Icons.shopping_bag_rounded,
        Color(0xFF68548E),
      ),
      salary => const CategoryStyle('Salary', Icons.payments_rounded, _green),
      freelance => const CategoryStyle(
        'Freelance',
        Icons.laptop_mac_rounded,
        Color(0xFF00639A),
      ),
      gift => const CategoryStyle(
        'Gift',
        Icons.card_giftcard_rounded,
        Color(0xFF8A3DB8),
      ),
      cash => const CategoryStyle(
        'Cash',
        Icons.account_balance_wallet_rounded,
        _green,
      ),
      transfer => const CategoryStyle(
        'Transfer',
        Icons.swap_horiz_rounded,
        _primary,
      ),
      other => const CategoryStyle('Other', Icons.more_horiz_rounded, _muted),
    };
  }
}

class CategoryStyle {
  const CategoryStyle(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

class WalletTransaction {
  const WalletTransaction({
    required this.title,
    required this.category,
    required this.amount,
    required this.type,
    required this.note,
  });

  final String title;
  final WalletCategory category;
  final double amount;
  final TransactionType type;
  final String note;
}
