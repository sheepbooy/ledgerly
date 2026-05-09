import 'package:uuid/uuid.dart';

import '../../../core_data/domain/models/budget.dart';
import '../../../core_data/domain/repositories/budget_repository.dart';

class BudgetStatus {
  final String? categoryId;
  final String? categoryName;
  final double budgetAmount;
  final double spentAmount;
  final double remaining;
  final double percentage;
  final bool isOverspent;
  final bool isWarning;

  const BudgetStatus({
    this.categoryId,
    this.categoryName,
    required this.budgetAmount,
    required this.spentAmount,
    required this.remaining,
    required this.percentage,
    required this.isOverspent,
    required this.isWarning,
  });
}

class OverspendAlert {
  final String? categoryId;
  final String categoryName;
  final double budgetAmount;
  final double spentAmount;
  final double overspendAmount;

  const OverspendAlert({
    this.categoryId,
    required this.categoryName,
    required this.budgetAmount,
    required this.spentAmount,
    required this.overspendAmount,
  });
}

class BudgetManager {
  final BudgetRepository _budgetRepo;
  final _uuid = const Uuid();

  // 预警阈值
  static const double _warningThreshold = 0.8; // 80%
  static const double _overspendThreshold = 1.0; // 100%

  BudgetManager(this._budgetRepo);

  /// 设置月度总预算
  Future<void> setMonthlyBudget({
    required String month,
    required double amount,
    required String userId,
  }) async {
    if (amount <= 0) {
      throw Exception('预算金额必须大于0');
    }

    final existing = await _budgetRepo.getByMonthAndCategory(month, null);

    if (existing != null) {
      await _budgetRepo.update(existing.copyWith(
        amount: amount,
        updatedAt: DateTime.now(),
      ));
    } else {
      await _budgetRepo.create(Budget(
        id: _uuid.v4(),
        month: month,
        amount: amount,
        userId: userId,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));
    }
  }

  /// 设置分类预算
  Future<void> setCategoryBudget({
    required String month,
    required String categoryId,
    required double amount,
    required String userId,
  }) async {
    if (amount <= 0) {
      throw Exception('预算金额必须大于0');
    }

    final existing = await _budgetRepo.getByMonthAndCategory(month, categoryId);

    if (existing != null) {
      await _budgetRepo.update(existing.copyWith(
        amount: amount,
        updatedAt: DateTime.now(),
      ));
    } else {
      await _budgetRepo.create(Budget(
        id: _uuid.v4(),
        month: month,
        categoryId: categoryId,
        amount: amount,
        userId: userId,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));
    }
  }

  /// 获取月度预算状态
  Future<List<BudgetStatus>> getBudgetStatus(String month) async {
    final budgets = await _budgetRepo.getByMonth(month);
    final statuses = <BudgetStatus>[];

    for (final budget in budgets) {
      final spent = await _budgetRepo.getSpentAmount(
        month,
        budget.categoryId,
      );

      final remaining = budget.amount - spent;
      final percentage = budget.amount > 0 ? (spent / budget.amount) : 0.0;

      statuses.add(BudgetStatus(
        categoryId: budget.categoryId,
        budgetAmount: budget.amount,
        spentAmount: spent,
        remaining: remaining,
        percentage: percentage,
        isOverspent: percentage >= _overspendThreshold,
        isWarning: percentage >= _warningThreshold,
      ));
    }

    return statuses;
  }

  /// 检查超支
  Future<List<OverspendAlert>> checkOverspend(String month) async {
    final statuses = await getBudgetStatus(month);
    final alerts = <OverspendAlert>[];

    for (final status in statuses) {
      if (status.isOverspent) {
        alerts.add(OverspendAlert(
          categoryId: status.categoryId,
          categoryName: status.categoryName ?? '总预算',
          budgetAmount: status.budgetAmount,
          spentAmount: status.spentAmount,
          overspendAmount: status.spentAmount - status.budgetAmount,
        ));
      }
    }

    return alerts;
  }

  /// 获取预警提醒
  Future<List<OverspendAlert>> getWarnings(String month) async {
    final statuses = await getBudgetStatus(month);
    final warnings = <OverspendAlert>[];

    for (final status in statuses) {
      if (status.isWarning && !status.isOverspent) {
        warnings.add(OverspendAlert(
          categoryId: status.categoryId,
          categoryName: status.categoryName ?? '总预算',
          budgetAmount: status.budgetAmount,
          spentAmount: status.spentAmount,
          overspendAmount: 0,
        ));
      }
    }

    return warnings;
  }

  /// 删除预算
  Future<void> deleteBudget(String id) async {
    await _budgetRepo.delete(id);
  }

  /// 获取指定月的所有预算
  Future<List<Budget>> getBudgetsByMonth(String month) async {
    return await _budgetRepo.getByMonth(month);
  }
}
