import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';

enum _ChartPeriod { daily, monthly }

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  _ChartPeriod _period = _ChartPeriod.daily;
  TransactionType _pieType = TransactionType.expense;

  @override
  Widget build(BuildContext context) {
    context.select<
      AppProvider,
      ({
        DateTime selectedMonth,
        List<TransactionItem> allTransactions,
        List<CategoryItem> allCategories,
      })
    >(
      (provider) => (
        selectedMonth: provider.selectedMonth,
        allTransactions: provider.allTransactions,
        allCategories: provider.allCategories,
      ),
    );
    final provider = context.read<AppProvider>();
    final cs = Theme.of(context).colorScheme;

    final periods = _period == _ChartPeriod.daily
        ? provider.dailySummaries(maxDays: 7)
        : provider.monthlySummaries(monthCount: 6);
    final catTotals = provider.categoryTotals(_pieType);

    return Scaffold(
      appBar: AppBar(
        title: const Text('กราฟสรุป'),
        actions: [const _AnalyticsRefreshButton(), const SizedBox(width: 4)],
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.refreshAll(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: [
            MonthPickerBar(
              month: provider.selectedMonth,
              onPrev: () => provider.changeMonth(-1),
              onNext: () => provider.changeMonth(1),
              onTapCurrent: () => provider.setMonth(DateTime.now()),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _SummaryMiniCard(
                    title: 'รายรับเดือนนี้',
                    amount: Formatters.currency(provider.monthIncome),
                    color: AppTheme.income(context),
                    icon: Icons.arrow_downward_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryMiniCard(
                    title: 'รายจ่ายเดือนนี้',
                    amount: Formatters.currency(provider.monthExpense),
                    color: AppTheme.expense(context),
                    icon: Icons.arrow_upward_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Bar chart card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        const Text(
                          'เปรียบเทียบรายรับ–รายจ่าย',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SegmentedButton<_ChartPeriod>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: _ChartPeriod.daily,
                              label: Text(
                                'รายวัน',
                                softWrap: false,
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                            ButtonSegment(
                              value: _ChartPeriod.monthly,
                              label: Text(
                                'รายเดือน',
                                softWrap: false,
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                          selected: {_period},
                          onSelectionChanged: (set) =>
                              setState(() => _period = set.first),
                          style: const ButtonStyle(
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _LegendDot(
                          color: AppTheme.income(context),
                          label: 'รายรับ',
                        ),
                        const SizedBox(width: 14),
                        _LegendDot(
                          color: AppTheme.expense(context),
                          label: 'รายจ่าย',
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 220,
                      child:
                          periods.every((p) => p.income == 0 && p.expense == 0)
                          ? Center(
                              child: Text(
                                'ยังไม่มีข้อมูลในช่วงเวลานี้',
                                style: TextStyle(
                                  color: cs.onSurfaceVariant,
                                  fontSize: 13,
                                ),
                              ),
                            )
                          : _ComparisonBarChart(periods: periods),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Category breakdown card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        const Text(
                          'สัดส่วนตามหมวดหมู่',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SegmentedButton<TransactionType>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: TransactionType.expense,
                              label: Text(
                                'รายจ่าย',
                                softWrap: false,
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                            ButtonSegment(
                              value: TransactionType.income,
                              label: Text(
                                'รายรับ',
                                softWrap: false,
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                          selected: {_pieType},
                          onSelectionChanged: (set) =>
                              setState(() => _pieType = set.first),
                          style: const ButtonStyle(
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (catTotals.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            'ยังไม่มี${_pieType.labelThai}ในเดือนนี้',
                            style: TextStyle(
                              color: cs.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      )
                    else ...[
                      SizedBox(
                        height: 200,
                        child: PieChart(
                          PieChartData(
                            sectionsSpace: 2.5,
                            centerSpaceRadius: 52,
                            sections: catTotals.map((ct) {
                              final color = Formatters.colorFromHex(
                                ct.category.color,
                              );
                              return PieChartSectionData(
                                color: color,
                                value: ct.total,
                                radius: 34,
                                title: ct.percent >= 8
                                    ? '${ct.percent.toStringAsFixed(0)}%'
                                    : '',
                                titleStyle: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ...catTotals.map((ct) {
                        final color = Formatters.colorFromHex(
                          ct.category.color,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              CategoryBadge(category: ct.category, size: 34),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            ct.category.name,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Text(
                                          Formatters.currency(ct.total),
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                            child: LinearProgressIndicator(
                                              value: (ct.percent / 100).clamp(
                                                0.0,
                                                1.0,
                                              ),
                                              minHeight: 6,
                                              backgroundColor: color.withValues(
                                                alpha: 0.14,
                                              ),
                                              color: color,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          width: 40,
                                          child: Text(
                                            '${ct.percent.toStringAsFixed(1)}%',
                                            textAlign: TextAlign.right,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: cs.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsRefreshButton extends StatelessWidget {
  const _AnalyticsRefreshButton();

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<AppProvider, bool>((p) => p.isLoading);
    return IconButton(
      onPressed: isLoading
          ? null
          : () => context.read<AppProvider>().refreshAll(),
      icon: const Icon(Icons.refresh_rounded),
      tooltip: 'รีเฟรชข้อมูล',
    );
  }
}

class _SummaryMiniCard extends StatelessWidget {
  const _SummaryMiniCard({
    required this.title,
    required this.amount,
    required this.color,
    required this.icon,
  });

  final String title;
  final String amount;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 4),
                Text(
                  title,
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              amount,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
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
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class _ComparisonBarChart extends StatelessWidget {
  const _ComparisonBarChart({required this.periods});

  final List<PeriodTotal> periods;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final incomeCol = AppTheme.income(context);
    final expenseCol = AppTheme.expense(context);

    double maxVal = 0;
    for (final p in periods) {
      if (p.income > maxVal) maxVal = p.income;
      if (p.expense > maxVal) maxVal = p.expense;
    }
    final maxY = maxVal <= 0 ? 100.0 : maxVal * 1.2;

    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (_) => FlLine(
            color: cs.outlineVariant.withValues(alpha: 0.4),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final p = periods[group.x];
              final label = rodIndex == 0 ? 'รายรับ' : 'รายจ่าย';
              return BarTooltipItem(
                '${p.label}\n$label: ${Formatters.currency(rod.toY)}',
                const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: maxY / 4,
              getTitlesWidget: (value, meta) => Text(
                Formatters.compactNumber(value),
                style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= periods.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    periods[idx].label,
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (int i = 0; i < periods.length; i++)
            BarChartGroupData(
              x: i,
              barsSpace: 3,
              barRods: [
                BarChartRodData(
                  toY: periods[i].income,
                  color: incomeCol,
                  width: 9,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
                BarChartRodData(
                  toY: periods[i].expense,
                  color: expenseCol,
                  width: 9,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
