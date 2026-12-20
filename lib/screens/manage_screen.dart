import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/budget_form_sheet.dart';
import '../widgets/category_form_sheet.dart';
import '../widgets/common_widgets.dart';

class ManageScreen extends StatelessWidget {
  const ManageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('งบประมาณ & หมวดหมู่'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'งบประมาณ'),
              Tab(text: 'หมวดหมู่'),
            ],
          ),
        ),
        body: const TabBarView(children: [_BudgetsTab(), _CategoriesTab()]),
      ),
    );
  }
}

class _BudgetsTab extends StatelessWidget {
  const _BudgetsTab();

  @override
  Widget build(BuildContext context) {
    context.select<
      AppProvider,
      ({
        DateTime selectedMonth,
        List<TransactionItem> allTransactions,
        List<BudgetItem> allBudgets,
        List<CategoryItem> allCategories,
        int warningThreshold,
      })
    >(
      (provider) => (
        selectedMonth: provider.selectedMonth,
        allTransactions: provider.allTransactions,
        allBudgets: provider.allBudgets,
        allCategories: provider.allCategories,
        warningThreshold: provider.warningThreshold,
      ),
    );
    final provider = context.read<AppProvider>();
    final cs = Theme.of(context).colorScheme;
    final progressList = provider.monthBudgetProgress;

    return RefreshIndicator(
      onRefresh: () => provider.refreshAll(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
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
                child: Text(
                  'เตือนเมื่อใช้ถึง ${provider.warningThreshold}% (เหลือง) และ 100% (แดง)',
                  style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: () => BudgetFormSheet.show(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('ตั้งงบ'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (progressList.isEmpty)
            EmptyStateCard(
              icon: Icons.track_changes_rounded,
              title: 'ยังไม่ได้ตั้งงบประมาณเดือนนี้',
              subtitle:
                  'กำหนดเพดานรายจ่ายต่อหมวดเพื่อให้แอปช่วยเตือนก่อนใช้เกินงบ',
              actionLabel: 'ตั้งงบประมาณแรก',
              onAction: () => BudgetFormSheet.show(context),
            )
          else
            ...progressList.map((p) {
              final barColor = switch (p.level) {
                BudgetAlertLevel.exceeded => AppTheme.dangerColor,
                BudgetAlertLevel.warning => AppTheme.warningColor,
                BudgetAlertLevel.normal => AppTheme.primaryTeal,
              };
              final statusLabel = switch (p.level) {
                BudgetAlertLevel.exceeded =>
                  'เกินงบ ${Formatters.currency(p.spent - p.budget.monthlyLimit)}',
                BudgetAlertLevel.warning =>
                  'ใกล้เต็มงบ (เหลือ ${Formatters.currency(p.remaining)})',
                BudgetAlertLevel.normal =>
                  'คงเหลือ ${Formatters.currency(p.remaining)}',
              };
              final budgetLabel = p.budget.isInherited
                  ? '$statusLabel • คงค่าจาก ${p.budget.month}'
                  : statusLabel;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: InkWell(
                    onTap: () =>
                        BudgetFormSheet.show(context, existing: p.budget),
                    borderRadius: BorderRadius.circular(18),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CategoryBadge(category: p.category, size: 40),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.category.name,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      budgetLabel,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            p.level == BudgetAlertLevel.normal
                                            ? cs.onSurfaceVariant
                                            : barColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${p.percent.toStringAsFixed(0)}%',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: barColor,
                                    ),
                                  ),
                                  Text(
                                    '${Formatters.currency(p.spent)} / ${Formatters.currency(p.budget.monthlyLimit)}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: p.ratio.clamp(0.0, 1.0),
                              minHeight: 8,
                              backgroundColor: barColor.withValues(alpha: 0.14),
                              color: barColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _CategoriesTab extends StatelessWidget {
  const _CategoriesTab();

  @override
  Widget build(BuildContext context) {
    context.select<AppProvider, List<CategoryItem>>((p) => p.allCategories);
    final provider = context.read<AppProvider>();
    final expenseCats = provider.activeCategoriesByType(
      TransactionType.expense,
    );
    final incomeCats = provider.activeCategoriesByType(TransactionType.income);

    return RefreshIndicator(
      onRefresh: () => provider.refreshAll(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'แตะหมวดหมู่เพื่อแก้ไขหรือลบ',
                  style: TextStyle(fontSize: 13),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: () => CategoryFormSheet.show(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('เพิ่มหมวด'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _CategorySection(
            title: 'หมวดรายจ่าย (${expenseCats.length})',
            categories: expenseCats,
            onAdd: () => CategoryFormSheet.show(
              context,
              initialType: TransactionType.expense,
            ),
          ),
          const SizedBox(height: 16),
          _CategorySection(
            title: 'หมวดรายรับ (${incomeCats.length})',
            categories: incomeCats,
            onAdd: () => CategoryFormSheet.show(
              context,
              initialType: TransactionType.income,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.title,
    required this.categories,
    required this.onAdd,
  });

  final String title;
  final List<CategoryItem> categories;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('เพิ่ม'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        ),
        if (categories.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Text(
                  'ยังไม่มีหมวดหมู่ในกลุ่มนี้',
                  style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                ),
              ),
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (int i = 0; i < categories.length; i++) ...[
                  ListTile(
                    leading: CategoryBadge(category: categories[i], size: 38),
                    title: Text(
                      categories[i].name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                      ),
                    ),
                    trailing: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: cs.onSurfaceVariant,
                    ),
                    onTap: () => CategoryFormSheet.show(
                      context,
                      existing: categories[i],
                    ),
                  ),
                  if (i < categories.length - 1)
                    const Divider(height: 1, indent: 68, endIndent: 16),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
