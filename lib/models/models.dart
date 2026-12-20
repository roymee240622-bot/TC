import 'package:flutter/foundation.dart';

enum TransactionType {
  income,
  expense;

  String get value => name;

  String get labelThai => this == income ? 'รายรับ' : 'รายจ่าย';

  static TransactionType fromString(String? raw) {
    return raw == 'income' ? TransactionType.income : TransactionType.expense;
  }
}

@immutable
class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
    this.isActive = true,
  });

  final String id;
  final String name;
  final TransactionType type;
  final String icon;
  final String color;
  final bool isActive;

  factory CategoryItem.fromJson(Map<String, dynamic> json) {
    final activeRaw = json['is_active'];
    final isActive = activeRaw is bool
        ? activeRaw
        : activeRaw == null
        ? true
        : activeRaw.toString().toLowerCase() != 'false' &&
              activeRaw.toString() != '0';
    return CategoryItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      type: TransactionType.fromString(json['type']?.toString()),
      icon: (json['icon'] ?? 'category').toString(),
      color: (json['color'] ?? '#0D9488').toString(),
      isActive: isActive,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.value,
    'icon': icon,
    'color': color,
    'is_active': isActive,
  };
}

@immutable
class TransactionItem {
  const TransactionItem({
    required this.id,
    required this.date,
    required this.type,
    required this.amount,
    required this.categoryId,
    this.note = '',
    this.createdAt = '',
  });

  final String id;
  final String date; // yyyy-MM-dd
  final TransactionType type;
  final double amount;
  final String categoryId;
  final String note;
  final String createdAt;

  factory TransactionItem.fromJson(Map<String, dynamic> json) {
    return TransactionItem(
      id: (json['id'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      type: TransactionType.fromString(json['type']?.toString()),
      amount: (json['amount'] is num)
          ? (json['amount'] as num).toDouble()
          : double.tryParse((json['amount'] ?? '0').toString()) ?? 0,
      categoryId: (json['category_id'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'type': type.value,
    'amount': amount,
    'category_id': categoryId,
    'note': note,
  };
}

@immutable
class BudgetItem {
  const BudgetItem({
    required this.id,
    required this.categoryId,
    required this.monthlyLimit,
    required this.month,
    this.isInherited = false,
  });

  final String id;
  final String categoryId;
  final double monthlyLimit;
  final String month; // yyyy-MM
  final bool isInherited;

  factory BudgetItem.fromJson(Map<String, dynamic> json) {
    return BudgetItem(
      id: (json['id'] ?? '').toString(),
      categoryId: (json['category_id'] ?? '').toString(),
      monthlyLimit: (json['monthly_limit'] is num)
          ? (json['monthly_limit'] as num).toDouble()
          : double.tryParse((json['monthly_limit'] ?? '0').toString()) ?? 0,
      month: (json['month'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'category_id': categoryId,
    'monthly_limit': monthlyLimit,
    'month': month,
  };
}

enum BudgetAlertLevel { normal, warning, exceeded }

@immutable
class BudgetProgress {
  const BudgetProgress({
    required this.budget,
    required this.category,
    required this.spent,
    required this.warningThresholdPercent,
  });

  final BudgetItem budget;
  final CategoryItem category;
  final double spent;
  final int warningThresholdPercent;

  double get ratio =>
      budget.monthlyLimit <= 0 ? 0 : (spent / budget.monthlyLimit);

  double get percent => ratio * 100;

  double get remaining => budget.monthlyLimit - spent;

  BudgetAlertLevel get level {
    if (percent >= 100) return BudgetAlertLevel.exceeded;
    if (percent >= warningThresholdPercent) return BudgetAlertLevel.warning;
    return BudgetAlertLevel.normal;
  }
}

@immutable
class CategoryTotal {
  const CategoryTotal({
    required this.category,
    required this.total,
    required this.percent,
  });

  final CategoryItem category;
  final double total;
  final double percent;
}

@immutable
class PeriodTotal {
  const PeriodTotal({
    required this.label,
    required this.income,
    required this.expense,
  });

  final String label;
  final double income;
  final double expense;
}
