import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:money_sheet_app/models/models.dart';
import 'package:money_sheet_app/providers/app_provider.dart';
import 'package:money_sheet_app/screens/settings_screen.dart';
import 'package:money_sheet_app/services/sheets_api_service.dart';
import 'package:money_sheet_app/services/settings_service.dart';
import 'package:money_sheet_app/utils/formatters.dart';
import 'package:provider/provider.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Formatters', () {
    test('formats Thai currency cleanly', () {
      expect(Formatters.currency(1250), '฿1,250');
      expect(Formatters.currency(1250.5), '฿1,250.50');
      expect(Formatters.currency(-500), '-฿500');
      expect(Formatters.currency(300, showSign: true, isIncome: true), '+฿300');
      expect(
        Formatters.currency(120, showSign: true, isIncome: false),
        '-฿120',
      );
    });

    test('formats month key and date key', () {
      final dt = DateTime(2026, 4, 7);
      expect(Formatters.monthKey(dt), '2026-04');
      expect(Formatters.dateKey(dt), '2026-04-07');
      expect(Formatters.thaiMonthYear(dt), 'เมษายน 2569');
    });

    test('parses hex colors', () {
      expect(
        Formatters.colorToHex(Formatters.colorFromHex('#0D9488')),
        '#0D9488',
      );
    });
  });

  group('BudgetProgress', () {
    const category = CategoryItem(
      id: 'cat_food',
      name: 'อาหาร',
      type: TransactionType.expense,
      icon: 'restaurant',
      color: '#F97316',
    );
    const budget = BudgetItem(
      id: 'b1',
      categoryId: 'cat_food',
      monthlyLimit: 5000,
      month: '2026-12',
    );

    test('normal below warning threshold', () {
      const p = BudgetProgress(
        budget: budget,
        category: category,
        spent: 3500,
        warningThresholdPercent: 80,
      );
      expect(p.level, BudgetAlertLevel.normal);
      expect(p.percent, 70);
      expect(p.remaining, 1500);
    });

    test('warning at 80% threshold', () {
      const p = BudgetProgress(
        budget: budget,
        category: category,
        spent: 4000,
        warningThresholdPercent: 80,
      );
      expect(p.level, BudgetAlertLevel.warning);
      expect(p.percent, 80);
    });

    test('exceeded at or above 100%', () {
      const p = BudgetProgress(
        budget: budget,
        category: category,
        spent: 5250,
        warningThresholdPercent: 80,
      );
      expect(p.level, BudgetAlertLevel.exceeded);
      expect(p.remaining, -250);
    });
  });

  group('Recurring budgets', () {
    test(
      'a new amount carries forward without changing earlier months',
      () async {
        final provider = AppProvider()..enterDemoMode();

        await provider.upsertBudget(
          categoryId: 'cat_food',
          monthlyLimit: 1000,
          month: '2024-01',
        );

        provider.setMonth(DateTime(2024, 2));
        var foodBudget = provider.monthBudgets.singleWhere(
          (budget) => budget.categoryId == 'cat_food',
        );
        expect(foodBudget.monthlyLimit, 1000);
        expect(foodBudget.month, '2024-01');
        expect(foodBudget.isInherited, true);

        provider.setMonth(DateTime(2025, 5));
        foodBudget = provider.monthBudgets.singleWhere(
          (budget) => budget.categoryId == 'cat_food',
        );
        expect(foodBudget.monthlyLimit, 1000);
        expect(foodBudget.isInherited, true);

        await provider.upsertBudget(
          categoryId: 'cat_food',
          monthlyLimit: 1500,
          month: '2025-06',
        );

        provider.setMonth(DateTime(2025, 5));
        foodBudget = provider.monthBudgets.singleWhere(
          (budget) => budget.categoryId == 'cat_food',
        );
        expect(foodBudget.monthlyLimit, 1000);

        provider.setMonth(DateTime(2026, 1));
        foodBudget = provider.monthBudgets.singleWhere(
          (budget) => budget.categoryId == 'cat_food',
        );
        expect(foodBudget.monthlyLimit, 1500);
        expect(foodBudget.month, '2025-06');
        expect(foodBudget.isInherited, true);
      },
    );
  });

  group('Refresh concurrency', () {
    const url = 'https://script.google.com/macros/s/test/exec';

    test('overlapping refreshes share one request', () async {
      final started = Completer<void>();
      final result = Completer<BootstrapResult>();
      var calls = 0;
      final provider = AppProvider(
        apiService: _FakeSheetsApiService((_) {
          calls++;
          if (!started.isCompleted) started.complete();
          return result.future;
        }),
        settingsService: _MemorySettingsService(),
      );

      final initialRefresh = provider.saveScriptUrlAndLoad(url);
      await started.future;
      final duplicateRefresh = provider.refreshAll();
      expect(calls, 1);

      result.complete(_bootstrapResult('fresh'));
      await Future.wait([initialRefresh, duplicateRefresh]);

      expect(calls, 1);
      expect(provider.isLoading, false);
    });

    test('a late response from an old URL cannot replace newer data', () async {
      final oldStarted = Completer<void>();
      final newStarted = Completer<void>();
      final oldResult = Completer<BootstrapResult>();
      final newResult = Completer<BootstrapResult>();
      final provider = AppProvider(
        apiService: _FakeSheetsApiService((url) {
          if (url.endsWith('/old/exec')) {
            oldStarted.complete();
            return oldResult.future;
          }
          newStarted.complete();
          return newResult.future;
        }),
        settingsService: _MemorySettingsService(),
      );

      final oldRefresh = provider.saveScriptUrlAndLoad(
        'https://script.google.com/macros/s/old/exec',
      );
      await oldStarted.future;
      final newRefresh = provider.saveScriptUrlAndLoad(
        'https://script.google.com/macros/s/new/exec',
      );
      await newStarted.future;

      oldResult.complete(_bootstrapResult('old URL'));
      await oldRefresh;
      expect(provider.isLoading, true);
      expect(provider.allTransactions, isEmpty);

      newResult.complete(_bootstrapResult('new URL'));
      await newRefresh;

      expect(provider.allTransactions.single.note, 'new URL');
      expect(provider.isLoading, false);
    });
  });

  testWidgets('settings hide Google Sheets connection controls', (
    tester,
  ) async {
    final provider = AppProvider()..enterDemoMode();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );

    expect(find.text('Apps Script Web App URL'), findsNothing);
    expect(find.text('ทดสอบเชื่อมต่อ'), findsNothing);
    expect(find.text('บันทึก URL'), findsNothing);
    expect(find.text('ยกเลิกการเชื่อมต่อชีทนี้'), findsNothing);
  });

  group('Models JSON parsing', () {
    test('parses transaction, category, and budget from Sheets JSON', () {
      final tx = TransactionItem.fromJson({
        'id': 'tx_1',
        'date': '2026-12-20',
        'type': 'expense',
        'amount': '180.5',
        'category_id': 'cat_food',
        'note': 'ก๋วยเตี๋ยว',
      });
      expect(tx.type, TransactionType.expense);
      expect(tx.amount, 180.5);
      expect(tx.note, 'ก๋วยเตี๋ยว');

      final cat = CategoryItem.fromJson({
        'id': 'cat_1',
        'name': 'กาแฟ',
        'type': 'expense',
        'icon': 'local_cafe',
        'color': '#F97316',
        'is_active': 'true',
      });
      expect(cat.isActive, true);

      final b = BudgetItem.fromJson({
        'id': 'bdg_1',
        'category_id': 'cat_1',
        'monthly_limit': 1500,
        'month': '2026-12',
      });
      expect(b.monthlyLimit, 1500);
    });

    test('validates Apps Script URL', () {
      expect(
        () => SheetsApiService.normalizeUrl(''),
        throwsA(isA<SheetsApiException>()),
      );
      expect(
        () => SheetsApiService.normalizeUrl('not-a-url'),
        throwsA(isA<SheetsApiException>()),
      );
      expect(
        SheetsApiService.normalizeUrl(
          '  https://script.google.com/macros/s/abc/exec  ',
        ),
        'https://script.google.com/macros/s/abc/exec',
      );
    });
  });

  group('Demo mode', () {
    test(
      'loads realistic Thai sample data and supports CRUD in memory',
      () async {
        final provider = AppProvider();
        provider.enterDemoMode();

        expect(provider.isDemoMode, true);
        expect(provider.isReady, true);
        expect(provider.activeCategories, isNotEmpty);
        expect(provider.monthTransactions, isNotEmpty);
        expect(provider.alertBudgets, isNotEmpty);
        expect(
          provider.alertBudgets.any(
            (b) => b.level == BudgetAlertLevel.exceeded,
          ),
          true,
        );
        expect(
          provider.alertBudgets.any((b) => b.level == BudgetAlertLevel.warning),
          true,
        );

        final beforeCount = provider.monthTransactions.length;
        await provider.addTransaction(
          date: DateTime.now(),
          type: TransactionType.expense,
          amount: 99,
          categoryId: 'cat_food',
          note: 'ทดสอบเพิ่มรายการ',
        );
        expect(provider.monthTransactions.length, beforeCount + 1);
      },
    );
  });
}

class _MemorySettingsService extends SettingsService {
  @override
  Future<void> saveScriptUrl(String url) async {}
}

class _FakeSheetsApiService extends SheetsApiService {
  _FakeSheetsApiService(this._fetchAll);

  final Future<BootstrapResult> Function(String url) _fetchAll;

  @override
  Future<BootstrapResult> fetchAll(String rawUrl, {String? month}) {
    return _fetchAll(rawUrl);
  }
}

BootstrapResult _bootstrapResult(String note) {
  return BootstrapResult(
    categories: const [],
    transactions: [
      TransactionItem(
        id: 'tx_result',
        date: Formatters.dateKey(DateTime.now()),
        type: TransactionType.expense,
        amount: 25,
        categoryId: 'cat_food',
        note: note,
      ),
    ],
    budgets: const [],
  );
}
