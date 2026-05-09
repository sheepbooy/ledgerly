import 'dart:io';
import 'dart:convert';
import 'package:intl/intl.dart';

import '../../../core_data/domain/models/transaction.dart';
import '../../../core_data/domain/repositories/transaction_repository.dart';
import '../../../core_data/domain/repositories/category_repository.dart';
import '../../../core_data/domain/repositories/budget_repository.dart';
import '../engines/report_engine.dart';

class ReportService {
  final TransactionRepository _transactionRepo;
  final CategoryRepository _categoryRepo;
  final BudgetRepository _budgetRepo;
  final ReportEngine _reportEngine;

  ReportService(
    this._transactionRepo,
    this._categoryRepo,
    this._budgetRepo,
    this._reportEngine,
  );

  /// 获取月度概览
  Future<MonthlyOverview> getMonthlyOverview(String month) async {
    final parts = month.split('-');
    final year = int.parse(parts[0]);
    final monthNum = int.parse(parts[1]);
    final start = DateTime(year, monthNum, 1);
    final end = DateTime(year, monthNum + 1, 0, 23, 59, 59);

    final transactions = await _transactionRepo.getAll(
      startDate: start,
      endDate: end,
    );

    final trend = _reportEngine.generateTrend(transactions, start, end);
    final budgets = await _budgetRepo.getByMonth(month);
    final budgetTotal = budgets.fold(0.0, (sum, b) => sum + b.amount);
    final budgetUsed = await _budgetRepo.getSpentAmount(month, null);

    // 获取分类统计
    final categories = await _categoryRepo.getAll();
    final categoryNames = {for (var c in categories) c.id: c.name};
    final categoryIcons = {for (var c in categories) c.id: c.icon};
    final categoryStats = _reportEngine.generateCategoryStats(
      transactions,
      categoryNames,
      categoryIcons,
    );

    final topCategory = categoryStats.isNotEmpty ? categoryStats.first : null;

    return MonthlyOverview(
      month: month,
      totalIncome: trend.totalIncome,
      totalExpense: trend.totalExpense,
      balance: trend.balance,
      budgetUsed: budgetUsed,
      budgetTotal: budgetTotal,
      transactionCount: transactions.length,
      topCategory: topCategory?.categoryName ?? '无',
      topCategoryAmount: topCategory?.amount ?? 0,
    );
  }

  /// 获取收支趋势
  Future<TrendData> getTrend(DateTime start, DateTime end) async {
    final transactions = await _transactionRepo.getAll(
      startDate: start,
      endDate: end,
    );
    return _reportEngine.generateTrend(transactions, start, end);
  }

  /// 获取分类统计
  Future<List<CategoryStat>> getCategoryStats(
    DateTime start,
    DateTime end,
  ) async {
    final transactions = await _transactionRepo.getAll(
      startDate: start,
      endDate: end,
    );

    final categories = await _categoryRepo.getAll();
    final categoryNames = {for (var c in categories) c.id: c.name};
    final categoryIcons = {for (var c in categories) c.id: c.icon};

    return _reportEngine.generateCategoryStats(
      transactions,
      categoryNames,
      categoryIcons,
    );
  }

  /// 获取预算状态
  Future<Map<String, dynamic>> getBudgetStatus(String month) async {
    final budgets = await _budgetRepo.getByMonth(month);
    final results = <String, dynamic>{};

    for (final budget in budgets) {
      final spent = await _budgetRepo.getSpentAmount(
        month,
        budget.categoryId,
      );
      results[budget.categoryId ?? 'total'] = {
        'budget': budget.amount,
        'spent': spent,
        'remaining': budget.amount - spent,
        'percentage': budget.amount > 0 ? (spent / budget.amount * 100) : 0,
      };
    }

    return results;
  }

  /// 获取消费洞察
  Future<List<Insight>> getInsights(String month) async {
    final parts = month.split('-');
    final year = int.parse(parts[0]);
    final monthNum = int.parse(parts[1]);

    final currentStart = DateTime(year, monthNum, 1);
    final currentEnd = DateTime(year, monthNum + 1, 0, 23, 59, 59);
    final lastStart = DateTime(year, monthNum - 1, 1);
    final lastEnd = DateTime(year, monthNum, 0, 23, 59, 59);

    final currentMonth = await _transactionRepo.getAll(
      startDate: currentStart,
      endDate: currentEnd,
    );
    final lastMonth = await _transactionRepo.getAll(
      startDate: lastStart,
      endDate: lastEnd,
    );

    final budgetTotal = await _budgetRepo.getSpentAmount(month, null);
    final budgets = await _budgetRepo.getByMonth(month);
    final totalBudget = budgets.fold(0.0, (sum, b) => sum + b.amount);

    return _reportEngine.generateInsights(
      currentMonth: currentMonth,
      lastMonth: lastMonth,
      budgetTotal: totalBudget,
      currentSpent: budgetTotal,
    );
  }

  /// 导出数据为CSV
  Future<File> exportToCsv(DateTime start, DateTime end) async {
    final transactions = await _transactionRepo.getAll(
      startDate: start,
      endDate: end,
    );

    final categories = await _categoryRepo.getAll();
    final categoryNames = {for (var c in categories) c.id: c.name};

    final buffer = StringBuffer();
    buffer.writeln('日期,类型,金额,分类,商户,备注');

    for (final tx in transactions) {
      final date = DateFormat('yyyy-MM-dd HH:mm').format(tx.createdAt);
      final type = tx.type == TransactionType.income ? '收入' : '支出';
      final category = categoryNames[tx.categoryId] ?? '未分类';
      final merchant = tx.merchant ?? '';
      final note = tx.note?.replaceAll(',', '，') ?? '';

      buffer.writeln('$date,$type,${tx.amount},$category,$merchant,$note');
    }

    final directory = Directory.systemTemp;
    final file = File('${directory.path}/ledgerly_export_${DateFormat('yyyyMMdd').format(DateTime.now())}.csv');
    await file.writeAsString(buffer.toString(), encoding: utf8);

    return file;
  }
}
