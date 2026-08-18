import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../database/seeds.dart';
import '../models/transaction.dart';
import '../providers/database_providers.dart';
import '../utils/formatters.dart';

const _primary = Color(0xFF2036BD);
const _green = Color(0xFF007A55);
const _background = Color(0xFFF8F9FA);
const _text = Color(0xFF191C1D);
const _muted = Color(0xFF60616D);

class ReportHeader extends StatelessWidget {
  const ReportHeader({super.key});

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
          _ReportMark(),
          SizedBox(width: 10),
          Text(
            'Reports',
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
          padding: const EdgeInsets.only(right: 20),
          child: Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFFFFD3C7), Color(0xFFBBC3FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x1A000000),
                  blurRadius: 0,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Color(0xFF5B3A42),
              size: 25,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReportMark extends StatelessWidget {
  const _ReportMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: const Color(0xFFE8EBFF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.bar_chart_rounded, color: _primary, size: 20),
    );
  }
}

class ReportPage extends ConsumerStatefulWidget {
  const ReportPage({super.key});

  @override
  ConsumerState<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends ConsumerState<ReportPage> {
  String _period = 'This Month';

  static const _periods = ['This Month', 'Last Month', 'Last 3 Months'];

  Future<void> _selectPeriod() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _PeriodSheet(periods: _periods, selected: _period),
    );

    if (selected != null && mounted) {
      setState(() => _period = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final records =
        ref.watch(transactionsProvider).valueOrNull ??
        const <TransactionWithCategory>[];
    final currencyCode = ref.watch(currencyCodeProvider);
    final stats = _ReportStats.from(records, _period);

    return ColoredBox(
      color: _background,
      child: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 112),
          children: [
            _InsightsHeader(period: _period, onPeriodTap: _selectPeriod),
            const SizedBox(height: 14),
            _ComparisonTip(stats: stats, currencyCode: currencyCode),
            const SizedBox(height: 22),
            _SummaryMetrics(stats: stats, currencyCode: currencyCode),
            const SizedBox(height: 16),
            _CashFlowCard(points: stats.cashFlow),
            const SizedBox(height: 16),
            _TopExpensesCard(
              records: stats.currentRecords,
              currencyCode: currencyCode,
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightsHeader extends StatelessWidget {
  const _InsightsHeader({required this.period, required this.onPeriodTap});

  final String period;
  final VoidCallback onPeriodTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEEEF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Insights',
                  style: TextStyle(
                    color: _text,
                    fontSize: 20,
                    height: 26 / 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Financial Overview',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onPeriodTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Text(
                    period,
                    style: const TextStyle(
                      color: _primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 7),
                  const Icon(
                    Icons.calendar_today_outlined,
                    color: _primary,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparisonTip extends StatelessWidget {
  const _ComparisonTip({required this.stats, required this.currencyCode});

  final _ReportStats stats;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3F52DD), Color(0xFF3348D6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x263B4FD2),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _TipIcon(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stats.comparisonTitle,
                  style: TextStyle(
                    color: Color(0xFFD7DAFF),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  stats.comparisonMessage(currencyCode),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    height: 20 / 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TipIcon extends StatelessWidget {
  const _TipIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.lightbulb_outline_rounded,
        color: _primary,
        size: 23,
      ),
    );
  }
}

class _SummaryMetrics extends StatelessWidget {
  const _SummaryMetrics({required this.stats, required this.currencyCode});

  final _ReportStats stats;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MetricCard(
            label: 'Total income',
            value: formatMoney(stats.current.income, currencyCode: currencyCode),
            icon: Icons.arrow_upward_rounded,
            color: _green,
            background: const Color(0xFFDDF8EB),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _MetricCard(
            label: 'Net savings',
            value: formatMoney(stats.current.saved, currencyCode: currencyCode),
            icon: Icons.savings_outlined,
            color: _primary,
            background: const Color(0xFFE8EBFF),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.background,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: background,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: _text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CashFlowCard extends StatelessWidget {
  const _CashFlowCard({required this.points});

  final List<_CashFlowPoint> points;

  @override
  Widget build(BuildContext context) {
    return _ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cash flow',
                      style: TextStyle(
                        color: _text,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Income compared with spending',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const _LegendDot(color: _primary, label: 'Income'),
              const SizedBox(width: 10),
              const _LegendDot(color: Color(0xFFBBC3FF), label: 'Spent'),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 184,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final point in points)
                  Expanded(
                    child: _CashFlowBars(
                      point: point,
                      maximum: points.fold<double>(
                        1,
                        (max, item) => [
                          max,
                          item.income,
                          item.spent,
                        ].reduce((a, b) => a > b ? a : b),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CashFlowBars extends StatelessWidget {
  const _CashFlowBars({required this.point, required this.maximum});

  final _CashFlowPoint point;
  final double maximum;

  @override
  Widget build(BuildContext context) {
    const chartHeight = 145.0;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox(
          height: chartHeight,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _AnimatedBar(
                height: chartHeight * point.income / maximum,
                color: _primary,
              ),
              const SizedBox(width: 4),
              _AnimatedBar(
                height: chartHeight * point.spent / maximum,
                color: const Color(0xFFBBC3FF),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          point.month,
          style: const TextStyle(
            color: _muted,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _AnimatedBar extends StatelessWidget {
  const _AnimatedBar({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      width: 10,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(color: _muted, fontSize: 10)),
      ],
    );
  }
}

class _TopExpensesCard extends StatelessWidget {
  const _TopExpensesCard({
    required this.records,
    required this.currencyCode,
  });

  final List<TransactionWithCategory> records;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {

    final totals = <String, double>{};
    final labels = <String, String>{};
    final icons = <String, IconData>{};
    final colors = <String, Color>{};

    for (final record in records.where((item) => item.type == 'expense')) {
      totals[record.categorySlug] =
          (totals[record.categorySlug] ?? 0) + record.amount;
      labels[record.categorySlug] = record.categoryName;
      icons[record.categorySlug] = iconFromKey(
        record.iconKey,
        fallback: Icons.receipt_long_rounded,
      );
      colors[record.categorySlug] =
          colorFromHex(record.colorHex) ?? _primary;
    }

    final spent = totals.values.fold<double>(0, (sum, value) => sum + value);
    final ranked = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final expenses = ranked.take(5).map((entry) {
      return _ExpenseData(
        labels[entry.key] ?? entry.key,
        formatMoney(entry.value, currencyCode: currencyCode),
        spent <= 0 ? 0 : entry.value / spent,
        icons[entry.key] ?? Icons.receipt_long_rounded,
        colors[entry.key] ?? _primary,
      );
    }).toList();

    return _ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top expenses',
            style: TextStyle(
              color: _text,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${formatMoney(spent, currencyCode: currencyCode)} spent this month',
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
          const SizedBox(height: 20),
          if (expenses.isEmpty)
            const Text(
              'No expenses yet.',
              style: TextStyle(color: _muted, fontSize: 14),
            )
          else
            ...expenses.map(
              (expense) => Padding(
                padding: const EdgeInsets.only(bottom: 17),
                child: _ExpenseRow(expense: expense),
              ),
            ),
        ],
      ),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({required this.expense});

  final _ExpenseData expense;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: expense.color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(expense.icon, color: expense.color, size: 20),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      expense.label,
                      style: const TextStyle(
                        color: _text,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    expense.amount,
                    style: const TextStyle(
                      color: _text,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  minHeight: 6,
                  value: expense.share,
                  backgroundColor: const Color(0xFFE7E8E9),
                  valueColor: AlwaysStoppedAnimation(expense.color),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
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
      child: child,
    );
  }
}

class _PeriodSheet extends StatelessWidget {
  const _PeriodSheet({required this.periods, required this.selected});

  final List<String> periods;
  final String selected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), blurRadius: 30),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD9DADB),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            ...periods.map(
              (period) => ListTile(
                minTileHeight: 52,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                title: Text(
                  period,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: period == selected
                    ? const Icon(Icons.check_rounded, color: _primary)
                    : null,
                onTap: () => Navigator.pop(context, period),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodTotals {
  const _PeriodTotals({this.income = 0, this.spent = 0});

  final double income;
  final double spent;

  double get saved => income - spent;
  bool get isEmpty => income == 0 && spent == 0;
}

class _ReportStats {
  const _ReportStats({
    required this.period,
    required this.current,
    required this.previous,
    required this.currentRecords,
    required this.cashFlow,
  });

  final String period;
  final _PeriodTotals current;
  final _PeriodTotals previous;
  final List<TransactionWithCategory> currentRecords;
  final List<_CashFlowPoint> cashFlow;

  factory _ReportStats.from(
    List<TransactionWithCategory> records,
    String period,
  ) {
    final now = DateTime.now();
    final currentRange = _rangeFor(period, now);
    final previousRange = _previousRangeFor(period, now);
    return _ReportStats(
      period: period,
      current: _totals(records, currentRange.$1, currentRange.$2),
      previous: _totals(records, previousRange.$1, previousRange.$2),
      currentRecords: [
        for (final record in records)
          if (!record.occurredAt.isBefore(currentRange.$1) &&
              record.occurredAt.isBefore(currentRange.$2))
            record,
      ],
      cashFlow: [
        for (var i = 5; i >= 0; i--)
          () {
            final start = DateTime(now.year, now.month - i);
            final end = DateTime(now.year, now.month - i + 1);
            final totals = _totals(records, start, end);
            return _CashFlowPoint(
              DateFormat.MMM().format(start),
              totals.income,
              totals.spent,
            );
          }(),
      ],
    );
  }

  String get comparisonTitle => switch (period) {
    'Last Month' => 'LAST MONTH VS MONTH BEFORE',
    'Last 3 Months' => 'LAST 3 MONTHS VS PRIOR 3',
    _ => 'THIS VS LAST MONTH',
  };

  String comparisonMessage(String currencyCode) {
    if (current.isEmpty && previous.isEmpty) {
      return 'Add income and expenses to compare this period with the last one.';
    }
    if (previous.isEmpty) {
      return 'This is your first period with data. You spent ${formatMoney(current.spent, currencyCode: currencyCode)} and saved ${formatMoney(current.saved, currencyCode: currencyCode)}.';
    }

    final spentDelta = current.spent - previous.spent;
    final savedDelta = current.saved - previous.saved;
    final spentText = previous.spent == 0
        ? 'You started spending ${formatMoney(current.spent, currencyCode: currencyCode)} this period.'
        : spentDelta < 0
        ? 'You spent ${_percent(previous.spent - current.spent, previous.spent)} less than last period (${formatMoney(spentDelta.abs(), currencyCode: currencyCode)}).'
        : spentDelta > 0
        ? 'You spent ${_percent(spentDelta, previous.spent)} more than last period (${formatMoney(spentDelta, currencyCode: currencyCode)}).'
        : 'Spending is unchanged from last period.';

    final savedText = savedDelta > 0
        ? 'You saved ${formatMoney(savedDelta, currencyCode: currencyCode)} more.'
        : savedDelta < 0
        ? 'You saved ${formatMoney(savedDelta.abs(), currencyCode: currencyCode)} less.'
        : 'Savings are about the same.';

    return '$spentText $savedText';
  }

  static String _percent(double part, double whole) {
    if (whole <= 0) return '0%';
    final value = (part / whole * 100).abs();
    return '${value.toStringAsFixed(value >= 10 ? 0 : 1)}%';
  }

  static _PeriodTotals _totals(
    List<TransactionWithCategory> records,
    DateTime start,
    DateTime end,
  ) {
    var income = 0.0;
    var spent = 0.0;
    for (final record in records) {
      if (record.occurredAt.isBefore(start) || !record.occurredAt.isBefore(end)) {
        continue;
      }
      if (record.isIncome) income += record.amount;
      if (record.isExpense) spent += record.amount;
    }
    return _PeriodTotals(income: income, spent: spent);
  }

  static (DateTime, DateTime) _rangeFor(String period, DateTime now) {
    final thisMonth = DateTime(now.year, now.month);
    return switch (period) {
      'Last Month' => (
        DateTime(now.year, now.month - 1),
        thisMonth,
      ),
      'Last 3 Months' => (
        DateTime(now.year, now.month - 2),
        DateTime(now.year, now.month + 1),
      ),
      _ => (thisMonth, DateTime(now.year, now.month + 1)),
    };
  }

  static (DateTime, DateTime) _previousRangeFor(String period, DateTime now) {
    final current = _rangeFor(period, now);
    final lengthMonths =
        (current.$2.year - current.$1.year) * 12 +
        current.$2.month -
        current.$1.month;
    final previousStart = DateTime(
      current.$1.year,
      current.$1.month - lengthMonths,
    );
    return (previousStart, current.$1);
  }
}

class _CashFlowPoint {
  const _CashFlowPoint(this.month, this.income, this.spent);

  final String month;
  final double income;
  final double spent;
}

class _ExpenseData {
  const _ExpenseData(
    this.label,
    this.amount,
    this.share,
    this.icon,
    this.color,
  );

  final String label;
  final String amount;
  final double share;
  final IconData icon;
  final Color color;
}
