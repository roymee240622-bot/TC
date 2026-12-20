import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';
import '../widgets/transaction_form_sheet.dart';

class OverviewScreen extends StatelessWidget {
  const OverviewScreen({
    super.key,
    required this.onOpenBudgets,
    this.onOpenSettings,
  });

  final VoidCallback onOpenBudgets;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    context.select<
      AppProvider,
      ({
        DateTime selectedMonth,
        List<TransactionItem> allTransactions,
        List<CategoryItem> allCategories,
        List<BudgetItem> allBudgets,
        bool isDemoMode,
        String? errorMessage,
        int warningThreshold,
      })
    >(
      (provider) => (
        selectedMonth: provider.selectedMonth,
        allTransactions: provider.allTransactions,
        allCategories: provider.allCategories,
        allBudgets: provider.allBudgets,
        isDemoMode: provider.isDemoMode,
        errorMessage: provider.errorMessage,
        warningThreshold: provider.warningThreshold,
      ),
    );
    final provider = context.read<AppProvider>();
    final cs = Theme.of(context).colorScheme;
    final transactions = provider.monthTransactions;
    final alerts = provider.alertBudgets;

    // จัดกลุ่มรายการตามวันที่
    final grouped = <String, List<TransactionItem>>{};
    for (final tx in transactions) {
      grouped.putIfAbsent(tx.date, () => []).add(tx);
    }
    final dateKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    final topWidgets = <Widget>[
      MonthPickerBar(
        month: provider.selectedMonth,
        onPrev: () => provider.changeMonth(-1),
        onNext: () => provider.changeMonth(1),
        onTapCurrent: () => provider.setMonth(DateTime.now()),
      ),
      const SizedBox(height: 14),
      if (provider.errorMessage != null) ...[
        ErrorBanner(
          message: provider.errorMessage!,
          onRetry: () => provider.refreshAll(),
        ),
        const SizedBox(height: 14),
      ],
      _BalanceCard(
        balance: provider.monthBalance,
        income: provider.monthIncome,
        expense: provider.monthExpense,
      ),
      if (alerts.isNotEmpty) ...[
        const SizedBox(height: 16),
        Row(
          children: [
            const Text(
              'แจ้งเตือนงบประมาณ',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            TextButton(
              onPressed: onOpenBudgets,
              child: const Text('ดูทั้งหมด'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ...alerts
            .take(3)
            .map(
              (p) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: BudgetAlertBanner(progress: p, onTap: onOpenBudgets),
              ),
            ),
      ],
      const SizedBox(height: 16),
      Row(
        children: [
          const Text(
            'รายการล่าสุด',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 8),
          if (transactions.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${transactions.length} รายการ',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: cs.primary,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 10),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('ภาพรวมการเงิน'),
        actions: [
          if (provider.isDemoMode)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: ActionChip(
                avatar: Icon(
                  Icons.science_outlined,
                  size: 15,
                  color: cs.primary,
                ),
                label: const Text(
                  'ข้อมูลตัวอย่าง',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
                onPressed: onOpenSettings,
                visualDensity: VisualDensity.compact,
                side: BorderSide(color: cs.primary.withValues(alpha: 0.3)),
                backgroundColor: cs.primary.withValues(alpha: 0.08),
              ),
            ),
          const _OverviewRefreshButton(),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.refreshAll(),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          itemCount:
              topWidgets.length + (transactions.isEmpty ? 1 : dateKeys.length),
          itemBuilder: (context, index) {
            if (index < topWidgets.length) return topWidgets[index];
            if (transactions.isEmpty) {
              return _EmptyTransactionsView(
                onAction: () => TransactionFormSheet.show(context),
              );
            }

            final dateKey = dateKeys[index - topWidgets.length];
            final items = grouped[dateKey]!;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 6),
                    child: Text(
                      Formatters.thaiDateLabel(dateKey),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Card(
                    child: Column(
                      children: [
                        for (int i = 0; i < items.length; i++) ...[
                          _TransactionTile(
                            item: items[i],
                            category: provider.categoryById(
                              items[i].categoryId,
                            ),
                            onTap: () => TransactionFormSheet.show(
                              context,
                              existing: items[i],
                            ),
                          ),
                          if (i < items.length - 1)
                            const Divider(height: 1, indent: 68, endIndent: 16),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OverviewRefreshButton extends StatelessWidget {
  const _OverviewRefreshButton();

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<AppProvider, bool>((p) => p.isLoading);
    return IconButton(
      onPressed: isLoading
          ? null
          : () => context.read<AppProvider>().refreshAll(),
      icon: isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.refresh_rounded),
      tooltip: 'รีเฟรชข้อมูลจาก Google Sheets',
    );
  }
}

class _EmptyTransactionsView extends StatelessWidget {
  const _EmptyTransactionsView({required this.onAction});

  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<AppProvider, bool>((p) => p.isLoading);
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return EmptyStateCard(
      icon: Icons.receipt_long_rounded,
      title: 'ยังไม่มีรายการในเดือนนี้',
      subtitle:
          'กดปุ่ม + ด้านล่างเพื่อเริ่มบันทึกรายรับ-รายจ่ายลง Google Sheets',
      actionLabel: 'บันทึกรายการแรก',
      onAction: onAction,
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.income,
    required this.expense,
  });

  final double balance;
  final double income;
  final double expense;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF0F766E), const Color(0xFF115E59)]
              : [const Color(0xFF0D9488), const Color(0xFF14B8A6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ยอดคงเหลือเดือนนี้',
            style: TextStyle(
              fontSize: 13.5,
              color: Colors.white.withValues(alpha: 0.88),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            Formatters.currency(balance),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  icon: Icons.arrow_downward_rounded,
                  label: 'รายรับ',
                  amount: Formatters.currency(income),
                  iconBg: Colors.white.withValues(alpha: 0.2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MiniStat(
                  icon: Icons.arrow_upward_rounded,
                  label: 'รายจ่าย',
                  amount: Formatters.currency(expense),
                  iconBg: Colors.white.withValues(alpha: 0.2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.label,
    required this.amount,
    required this.iconBg,
  });

  final IconData icon;
  final String label;
  final String amount;
  final Color iconBg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
                Text(
                  amount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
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

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.item,
    required this.category,
    required this.onTap,
  });

  final TransactionItem item;
  final CategoryItem category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isIncome = item.type == TransactionType.income;
    final amountColor = isIncome
        ? AppTheme.income(context)
        : AppTheme.expense(context);
    final cs = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CategoryBadge(category: category, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.name,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (item.note.isNotEmpty)
                    Text(
                      item.note,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              Formatters.currency(
                item.amount,
                showSign: true,
                isIncome: isIncome,
              ),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: amountColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
