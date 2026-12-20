import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/demo_data.dart';
import '../services/settings_service.dart';
import '../services/sheets_api_service.dart';
import '../utils/formatters.dart';

class AppProvider extends ChangeNotifier {
  AppProvider({SheetsApiService? apiService, SettingsService? settingsService})
    : _api = apiService ?? SheetsApiService(),
      _settings = settingsService ?? SettingsService();

  final SheetsApiService _api;
  final SettingsService _settings;

  bool _initialized = false;
  bool _isLoading = false;
  bool _isDemoMode = false;
  int _demoSeq = 1;
  String? _errorMessage;
  Future<void>? _refreshFuture;
  String? _refreshUrl;
  int _refreshGeneration = 0;

  String _scriptUrl = '';
  ThemeMode _themeMode = ThemeMode.system;
  int _warningThreshold = 80;

  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  List<CategoryItem> _categories = const [];
  List<TransactionItem> _transactions = const [];
  List<BudgetItem> _budgets = const [];
  List<TransactionItem>? _cachedMonthTransactions;
  List<TransactionItem>? _cachedMonthTransactionsSource;
  String? _cachedMonthTransactionsKey;
  ({double income, double expense})? _cachedMonthTotals;
  List<TransactionItem>? _cachedMonthTotalsSource;
  String? _cachedMonthTotalsKey;

  bool get initialized => _initialized;
  bool get isLoading => _isLoading;
  bool get isDemoMode => _isDemoMode;
  String? get errorMessage => _errorMessage;

  String get scriptUrl => _scriptUrl;
  bool get hasScriptUrl => _scriptUrl.trim().isNotEmpty;
  bool get isReady => hasScriptUrl || _isDemoMode;
  ThemeMode get themeMode => _themeMode;
  int get warningThreshold => _warningThreshold;

  DateTime get selectedMonth => _selectedMonth;
  String get selectedMonthKey => Formatters.monthKey(_selectedMonth);

  List<CategoryItem> get allCategories => _categories;
  List<CategoryItem> get activeCategories =>
      _categories.where((c) => c.isActive).toList();
  List<CategoryItem> activeCategoriesByType(TransactionType type) =>
      _categories.where((c) => c.isActive && c.type == type).toList();

  List<TransactionItem> get allTransactions => _transactions;
  List<BudgetItem> get allBudgets => _budgets;

  CategoryItem categoryById(String id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return CategoryItem(
      id: id,
      name: 'ไม่ระบุหมวดหมู่',
      type: TransactionType.expense,
      icon: 'category',
      color: '#64748B',
      isActive: false,
    );
  }

  /// รายการเฉพาะเดือนที่เลือก
  List<TransactionItem> get monthTransactions {
    final key = selectedMonthKey;
    if (identical(_cachedMonthTransactionsSource, _transactions) &&
        _cachedMonthTransactionsKey == key) {
      return _cachedMonthTransactions!;
    }

    final transactions = _transactions
        .where((t) => t.date.startsWith(key))
        .toList(growable: false);
    _cachedMonthTransactionsSource = _transactions;
    _cachedMonthTransactionsKey = key;
    _cachedMonthTransactions = transactions;
    return transactions;
  }

  /// งบที่มีผลกับเดือนที่เลือก โดยสืบทอดค่าล่าสุดจากเดือนก่อนหน้า
  List<BudgetItem> get monthBudgets {
    final key = selectedMonthKey;
    final latestByCategory = <String, BudgetItem>{};
    for (final budget in _budgets) {
      if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(budget.month) ||
          budget.month.compareTo(key) > 0) {
        continue;
      }

      final current = latestByCategory[budget.categoryId];
      if (current == null || budget.month.compareTo(current.month) > 0) {
        latestByCategory[budget.categoryId] = budget;
      }
    }

    return latestByCategory.values
        .map((budget) {
          if (budget.month == key) return budget;
          return BudgetItem(
            id: budget.id,
            categoryId: budget.categoryId,
            monthlyLimit: budget.monthlyLimit,
            month: budget.month,
            isInherited: true,
          );
        })
        .toList(growable: false);
  }

  ({double income, double expense}) get _monthTotals {
    final key = selectedMonthKey;
    final transactions = monthTransactions;
    if (identical(_cachedMonthTotalsSource, transactions) &&
        _cachedMonthTotalsKey == key) {
      return _cachedMonthTotals!;
    }

    var income = 0.0;
    var expense = 0.0;
    for (final transaction in transactions) {
      if (transaction.type == TransactionType.income) {
        income += transaction.amount;
      } else {
        expense += transaction.amount;
      }
    }
    final totals = (income: income, expense: expense);
    _cachedMonthTotalsSource = transactions;
    _cachedMonthTotalsKey = key;
    _cachedMonthTotals = totals;
    return totals;
  }

  double get monthIncome => _monthTotals.income;

  double get monthExpense => _monthTotals.expense;

  double get monthBalance => monthIncome - monthExpense;

  /// ความคืบหน้างบประมาณของเดือนที่เลือก
  List<BudgetProgress> get monthBudgetProgress {
    final spentByCat = <String, double>{};
    for (final tx in monthTransactions) {
      if (tx.type == TransactionType.expense) {
        spentByCat[tx.categoryId] =
            (spentByCat[tx.categoryId] ?? 0) + tx.amount;
      }
    }
    final list = monthBudgets.map((budget) {
      final category = categoryById(budget.categoryId);
      final spent = spentByCat[budget.categoryId] ?? 0;
      return BudgetProgress(
        budget: budget,
        category: category,
        spent: spent,
        warningThresholdPercent: _warningThreshold,
      );
    }).toList();
    list.sort((a, b) => b.percent.compareTo(a.percent));
    return list;
  }

  /// งบประมาณที่ใกล้เต็มหรือเกินแล้ว
  List<BudgetProgress> get alertBudgets => monthBudgetProgress
      .where((p) => p.level != BudgetAlertLevel.normal)
      .toList();

  /// สรุปยอดตามหมวดหมู่สำหรับกราฟวงกลม (เฉพาะเดือนที่เลือก)
  List<CategoryTotal> categoryTotals(TransactionType type) {
    final totals = <String, double>{};
    double grandTotal = 0;
    for (final tx in monthTransactions) {
      if (tx.type != type) continue;
      totals[tx.categoryId] = (totals[tx.categoryId] ?? 0) + tx.amount;
      grandTotal += tx.amount;
    }
    if (grandTotal <= 0) return const [];
    final items = totals.entries.map((e) {
      return CategoryTotal(
        category: categoryById(e.key),
        total: e.value,
        percent: (e.value / grandTotal) * 100,
      );
    }).toList();
    items.sort((a, b) => b.total.compareTo(a.total));
    return items;
  }

  /// สรุปรายวันย้อนหลังสำหรับเดือนที่เลือก (แสดงทุกวันที่มีข้อมูล หรือ 7 วันล่าสุดของเดือน)
  List<PeriodTotal> dailySummaries({int maxDays = 7}) {
    final incomeByDay = <String, double>{};
    final expenseByDay = <String, double>{};
    final daysSet = <String>{};

    for (final tx in monthTransactions) {
      daysSet.add(tx.date);
      if (tx.type == TransactionType.income) {
        incomeByDay[tx.date] = (incomeByDay[tx.date] ?? 0) + tx.amount;
      } else {
        expenseByDay[tx.date] = (expenseByDay[tx.date] ?? 0) + tx.amount;
      }
    }

    // หากเดือนนี้เป็นเดือนปัจจุบัน ให้เติมวันที่ย้อนหลัง 7 วันให้กราฟดูต่อเนื่อง
    final now = DateTime.now();
    if (_selectedMonth.year == now.year && _selectedMonth.month == now.month) {
      for (int i = 0; i < maxDays; i++) {
        final d = now.subtract(Duration(days: i));
        if (d.month == _selectedMonth.month && d.year == _selectedMonth.year) {
          daysSet.add(Formatters.dateKey(d));
        }
      }
    }

    final sortedDays = daysSet.toList()..sort();
    final slice = sortedDays.length > maxDays
        ? sortedDays.sublist(sortedDays.length - maxDays)
        : sortedDays;

    return slice.map((day) {
      final dt = Formatters.parseDate(day);
      return PeriodTotal(
        label: '${dt.day}/${dt.month}',
        income: incomeByDay[day] ?? 0,
        expense: expenseByDay[day] ?? 0,
      );
    }).toList();
  }

  /// สรุปรายเดือน 6 เดือนล่าสุดนับจากเดือนที่เลือก
  List<PeriodTotal> monthlySummaries({int monthCount = 6}) {
    final result = <PeriodTotal>[];
    for (int i = monthCount - 1; i >= 0; i--) {
      final dt = DateTime(_selectedMonth.year, _selectedMonth.month - i);
      final key = Formatters.monthKey(dt);
      double inc = 0;
      double exp = 0;
      for (final tx in _transactions) {
        if (!tx.date.startsWith(key)) continue;
        if (tx.type == TransactionType.income) {
          inc += tx.amount;
        } else {
          exp += tx.amount;
        }
      }
      result.add(
        PeriodTotal(
          label: Formatters.thaiMonthsShort[dt.month - 1],
          income: inc,
          expense: exp,
        ),
      );
    }
    return result;
  }

  // ---------- Lifecycle & Settings ----------

  Future<void> init() async {
    _scriptUrl = await _settings.loadScriptUrl();
    _themeMode = await _settings.loadThemeMode();
    _warningThreshold = await _settings.loadWarningThreshold();
    _initialized = true;
    notifyListeners();

    if (hasScriptUrl) {
      await refreshAll();
    } else {
      // โหลดข้อมูลตัวอย่างทันทีเพื่อให้เปิดดูและทดลองใช้งานแอปตัวอย่างได้เลย
      enterDemoMode();
    }
  }

  void enterDemoMode() {
    _invalidatePendingRefresh();
    final now = DateTime.now();
    _isDemoMode = true;
    _errorMessage = null;
    _selectedMonth = DateTime(now.year, now.month);
    _categories = DemoData.categories();
    _transactions = DemoData.transactions(now);
    _budgets = DemoData.budgets(now);
    notifyListeners();
  }

  void exitDemoMode() {
    _invalidatePendingRefresh();
    _isDemoMode = false;
    if (!hasScriptUrl) {
      _categories = const [];
      _transactions = const [];
      _budgets = const [];
    }
    _errorMessage = null;
    notifyListeners();
  }

  void changeMonth(int delta) {
    _selectedMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + delta,
    );
    notifyListeners();
  }

  void setMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _settings.saveThemeMode(mode);
  }

  Future<void> setWarningThreshold(int percent) async {
    _warningThreshold = percent.clamp(50, 95);
    notifyListeners();
    await _settings.saveWarningThreshold(_warningThreshold);
  }

  Future<String> testConnection(String url) async {
    return _api.ping(url);
  }

  Future<void> saveScriptUrlAndLoad(String url) async {
    final clean = SheetsApiService.normalizeUrl(url);
    await _settings.saveScriptUrl(clean);
    _invalidatePendingRefresh();
    _scriptUrl = clean;
    _isDemoMode = false;
    notifyListeners();
    await refreshAll();
  }

  Future<void> clearScriptUrl() async {
    await _settings.saveScriptUrl('');
    _invalidatePendingRefresh();
    _scriptUrl = '';
    _isDemoMode = false;
    _categories = const [];
    _transactions = const [];
    _budgets = const [];
    _errorMessage = null;
    notifyListeners();
  }

  // ---------- Online Data Operations ----------

  Future<void> refreshAll() {
    if (_isDemoMode) {
      _errorMessage = null;
      notifyListeners();
      return Future<void>.value();
    }
    if (!hasScriptUrl) return Future<void>.value();
    if (_refreshFuture != null && _refreshUrl == _scriptUrl) {
      return _refreshFuture!;
    }

    final generation = ++_refreshGeneration;
    final url = _scriptUrl;
    _refreshUrl = url;
    final future = _performRefresh(url, generation);
    _refreshFuture = future;
    return future;
  }

  Future<void> _performRefresh(String url, int generation) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _api.fetchAll(url);
      if (generation != _refreshGeneration ||
          url != _scriptUrl ||
          _isDemoMode) {
        return;
      }
      _categories = result.categories;
      _transactions = result.transactions;
      _budgets = result.budgets;
    } catch (e) {
      if (generation == _refreshGeneration) {
        _errorMessage = e.toString();
      }
    } finally {
      if (generation == _refreshGeneration) {
        _isLoading = false;
        _refreshFuture = null;
        _refreshUrl = null;
        notifyListeners();
      }
    }
  }

  void _invalidatePendingRefresh() {
    _refreshGeneration++;
    _refreshFuture = null;
    _refreshUrl = null;
    _isLoading = false;
  }

  Future<void> addTransaction({
    required DateTime date,
    required TransactionType type,
    required double amount,
    required String categoryId,
    required String note,
  }) async {
    if (_isDemoMode) {
      final created = TransactionItem(
        id: 'demo_tx_user_${_demoSeq++}',
        date: Formatters.dateKey(date),
        type: type,
        amount: amount,
        categoryId: categoryId,
        note: note.trim(),
        createdAt: DateTime.now().toIso8601String(),
      );
      _transactions = [created, ..._transactions]..sort(_compareTx);
      notifyListeners();
      return;
    }
    await _runMutation(() async {
      final created = await _api.addTransaction(
        _scriptUrl,
        date: Formatters.dateKey(date),
        type: type,
        amount: amount,
        categoryId: categoryId,
        note: note.trim(),
      );
      _transactions = [created, ..._transactions]..sort(_compareTx);
    });
  }

  Future<void> updateTransaction(TransactionItem updated) async {
    if (_isDemoMode) {
      _transactions =
          _transactions.map((t) => t.id == updated.id ? updated : t).toList()
            ..sort(_compareTx);
      notifyListeners();
      return;
    }
    await _runMutation(() async {
      final saved = await _api.updateTransaction(_scriptUrl, updated);
      _transactions =
          _transactions.map((t) => t.id == saved.id ? saved : t).toList()
            ..sort(_compareTx);
    });
  }

  Future<void> deleteTransaction(String id) async {
    if (_isDemoMode) {
      _transactions = _transactions.where((t) => t.id != id).toList();
      notifyListeners();
      return;
    }
    await _runMutation(() async {
      await _api.deleteTransaction(_scriptUrl, id);
      _transactions = _transactions.where((t) => t.id != id).toList();
    });
  }

  Future<void> addCategory({
    required String name,
    required TransactionType type,
    required String icon,
    required String color,
  }) async {
    if (_isDemoMode) {
      final created = CategoryItem(
        id: 'demo_cat_user_${_demoSeq++}',
        name: name.trim(),
        type: type,
        icon: icon,
        color: color,
      );
      _categories = [..._categories, created];
      notifyListeners();
      return;
    }
    await _runMutation(() async {
      final created = await _api.addCategory(
        _scriptUrl,
        name: name.trim(),
        type: type,
        icon: icon,
        color: color,
      );
      _categories = [..._categories, created];
    });
  }

  Future<void> updateCategory(CategoryItem category) async {
    if (_isDemoMode) {
      _categories = _categories
          .map((c) => c.id == category.id ? category : c)
          .toList();
      notifyListeners();
      return;
    }
    await _runMutation(() async {
      final saved = await _api.updateCategory(_scriptUrl, category);
      _categories = _categories
          .map((c) => c.id == saved.id ? saved : c)
          .toList();
    });
  }

  Future<void> deleteCategory(String id) async {
    if (_isDemoMode) {
      _categories = _categories
          .map(
            (c) => c.id == id
                ? CategoryItem(
                    id: c.id,
                    name: c.name,
                    type: c.type,
                    icon: c.icon,
                    color: c.color,
                    isActive: false,
                  )
                : c,
          )
          .toList();
      notifyListeners();
      return;
    }
    await _runMutation(() async {
      await _api.deleteCategory(_scriptUrl, id);
      _categories = _categories
          .map(
            (c) => c.id == id
                ? CategoryItem(
                    id: c.id,
                    name: c.name,
                    type: c.type,
                    icon: c.icon,
                    color: c.color,
                    isActive: false,
                  )
                : c,
          )
          .toList();
    });
  }

  Future<void> upsertBudget({
    required String categoryId,
    required double monthlyLimit,
    required String month,
  }) async {
    if (_isDemoMode) {
      final idx = _budgets.indexWhere(
        (b) => b.categoryId == categoryId && b.month == month,
      );
      if (idx >= 0) {
        final existing = _budgets[idx];
        final updated = BudgetItem(
          id: existing.id,
          categoryId: categoryId,
          monthlyLimit: monthlyLimit,
          month: month,
        );
        _budgets = [
          for (int i = 0; i < _budgets.length; i++)
            i == idx ? updated : _budgets[i],
        ];
      } else {
        _budgets = [
          ..._budgets,
          BudgetItem(
            id: 'demo_bdg_user_${_demoSeq++}',
            categoryId: categoryId,
            monthlyLimit: monthlyLimit,
            month: month,
          ),
        ];
      }
      notifyListeners();
      return;
    }
    await _runMutation(() async {
      final saved = await _api.upsertBudget(
        _scriptUrl,
        categoryId: categoryId,
        monthlyLimit: monthlyLimit,
        month: month,
      );
      final exists = _budgets.any((b) => b.id == saved.id);
      if (exists) {
        _budgets = _budgets.map((b) => b.id == saved.id ? saved : b).toList();
      } else {
        _budgets = [..._budgets, saved];
      }
    });
  }

  Future<void> deleteBudget(String id) async {
    if (_isDemoMode) {
      _budgets = _budgets.where((b) => b.id != id).toList();
      notifyListeners();
      return;
    }
    await _runMutation(() async {
      await _api.deleteBudget(_scriptUrl, id);
      _budgets = _budgets.where((b) => b.id != id).toList();
    });
  }

  Future<void> _runMutation(Future<void> Function() task) async {
    await task();
    notifyListeners();
  }

  int _compareTx(TransactionItem a, TransactionItem b) {
    final dateCmp = b.date.compareTo(a.date);
    if (dateCmp != 0) return dateCmp;
    return b.createdAt.compareTo(a.createdAt);
  }
}
