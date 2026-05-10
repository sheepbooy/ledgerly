import '../../../core_data/domain/models/transaction.dart';

class TrendData {
  final List<DayData> days;
  final double totalIncome;
  final double totalExpense;
  final double balance;

  const TrendData({
    required this.days,
    required this.totalIncome,
    required this.totalExpense,
    required this.balance,
  });
}

class DayData {
  final DateTime date;
  final double income;
  final double expense;

  const DayData({
    required this.date,
    required this.income,
    required this.expense,
  });
}

class CategoryStat {
  final String categoryId;
  final String categoryName;
  final String categoryIcon;
  final double amount;
  final double percentage;
  final int count;

  const CategoryStat({
    required this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.amount,
    required this.percentage,
    required this.count,
  });
}

class MonthlyOverview {
  final String month;
  final double totalIncome;
  final double totalExpense;
  final double balance;
  final double budgetUsed;
  final double budgetTotal;
  final int transactionCount;
  final String topCategory;
  final double topCategoryAmount;

  const MonthlyOverview({
    required this.month,
    required this.totalIncome,
    required this.totalExpense,
    required this.balance,
    required this.budgetUsed,
    required this.budgetTotal,
    required this.transactionCount,
    required this.topCategory,
    required this.topCategoryAmount,
  });
}

class Insight {
  final InsightType type;
  final String title;
  final String description;
  final String? suggestion;

  const Insight({
    required this.type,
    required this.title,
    required this.description,
    this.suggestion,
  });
}

enum InsightType {
  increase, // 支出增加
  decrease, // 支出减少
  overspend, // 超支
  saving, // 节省
  trend, // 趋势
}

class ReportEngine {
  /// 生成趋势数据
  TrendData generateTrend(
    List<Transaction> transactions,
    DateTime start,
    DateTime end,
  ) {
    final days = <DayData>[];
    final dayMap = <String, DayData>{};

    // 初始化每一天
    for (var d = start; d.isBefore(end); d = d.add(const Duration(days: 1))) {
      final key = _dateKey(d);
      dayMap[key] = DayData(date: d, income: 0, expense: 0);
    }

    // 汇总交易
    double totalIncome = 0;
    double totalExpense = 0;

    for (final tx in transactions) {
      if (tx.status != TransactionStatus.confirmed) continue;

      final key = _dateKey(tx.createdAt);
      final existing = dayMap[key];
      if (existing == null) continue;

      if (tx.type == TransactionType.income) {
        dayMap[key] = DayData(
          date: existing.date,
          income: existing.income + tx.amount,
          expense: existing.expense,
        );
        totalIncome += tx.amount;
      } else if (tx.type == TransactionType.expense) {
        dayMap[key] = DayData(
          date: existing.date,
          income: existing.income,
          expense: existing.expense + tx.amount,
        );
        totalExpense += tx.amount;
      }
    }

    days.addAll(dayMap.values.toList()..sort((a, b) => a.date.compareTo(b.date)));

    return TrendData(
      days: days,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      balance: totalIncome - totalExpense,
    );
  }

  /// 生成分类统计
  List<CategoryStat> generateCategoryStats(
    List<Transaction> transactions,
    Map<String, String> categoryNames,
    Map<String, String> categoryIcons,
  ) {
    final categoryAmounts = <String, double>{};
    final categoryCounts = <String, int>{};
    double totalExpense = 0;

    for (final tx in transactions) {
      if (tx.status != TransactionStatus.confirmed) continue;
      if (tx.type != TransactionType.expense) continue;

      categoryAmounts[tx.categoryId] =
          (categoryAmounts[tx.categoryId] ?? 0) + tx.amount;
      categoryCounts[tx.categoryId] =
          (categoryCounts[tx.categoryId] ?? 0) + 1;
      totalExpense += tx.amount;
    }

    final stats = <CategoryStat>[];
    for (final entry in categoryAmounts.entries) {
      final percentage = totalExpense > 0
          ? (entry.value / totalExpense * 100)
          : 0.0;

      stats.add(CategoryStat(
        categoryId: entry.key,
        categoryName: categoryNames[entry.key] ?? '未分类',
        categoryIcon: categoryIcons[entry.key] ?? '📦',
        amount: entry.value,
        percentage: percentage,
        count: categoryCounts[entry.key] ?? 0,
      ));
    }

    // 按金额降序排序
    stats.sort((a, b) => b.amount.compareTo(a.amount));

    return stats;
  }

  /// 生成消费洞察
  List<Insight> generateInsights({
    required List<Transaction> currentMonth,
    required List<Transaction> lastMonth,
    required double budgetTotal,
    required double currentSpent,
  }) {
    final insights = <Insight>[];

    // 计算上月总支出
    double lastMonthExpense = 0;
    for (final tx in lastMonth) {
      if (tx.status == TransactionStatus.confirmed &&
          tx.type == TransactionType.expense) {
        lastMonthExpense += tx.amount;
      }
    }

    // 洞察1：与上月对比
    if (lastMonthExpense > 0) {
      final changePercent =
          ((currentSpent - lastMonthExpense) / lastMonthExpense * 100);

      if (changePercent > 20) {
        insights.add(Insight(
          type: InsightType.increase,
          title: '本月支出增加',
          description: '本月支出比上月增加${changePercent.toStringAsFixed(0)}%',
          suggestion: '建议检查是否有不必要的开支',
        ));
      } else if (changePercent < -10) {
        insights.add(Insight(
          type: InsightType.decrease,
          title: '本月支出减少',
          description: '本月支出比上月减少${changePercent.abs().toStringAsFixed(0)}%',
          suggestion: '继续保持良好的消费习惯',
        ));
      }
    }

    // 洞察2：预算使用情况
    if (budgetTotal > 0) {
      final usagePercent = (currentSpent / budgetTotal * 100);
      if (usagePercent > 100) {
        insights.add(Insight(
          type: InsightType.overspend,
          title: '本月已超支',
          description: '本月支出已超出预算${(usagePercent - 100).toStringAsFixed(0)}%',
          suggestion: '建议减少非必要开支',
        ));
      } else if (usagePercent > 80) {
        insights.add(Insight(
          type: InsightType.trend,
          title: '预算即将用完',
          description: '本月预算已使用${usagePercent.toStringAsFixed(0)}%',
          suggestion: '请注意控制后续支出',
        ));
      }
    }

    // 洞察3：支出趋势
    final weeklyData = _groupByWeek(currentMonth);
    if (weeklyData.length >= 3) {
      final recentWeeks = weeklyData.reversed.take(3).toList();
      if (recentWeeks.length == 3) {
        final isIncreasing = recentWeeks[0] > recentWeeks[1] &&
            recentWeeks[1] > recentWeeks[2];
        if (isIncreasing) {
          insights.add(const Insight(
            type: InsightType.trend,
            title: '支出呈上升趋势',
            description: '最近三周支出持续增加',
            suggestion: '建议关注支出增长的原因',
          ));
        }
      }
    }

    return insights;
  }

  String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  List<double> _groupByWeek(List<Transaction> transactions) {
    final weekTotals = <int, double>{};

    for (final tx in transactions) {
      if (tx.status != TransactionStatus.confirmed ||
          tx.type != TransactionType.expense) {
        continue;
      }

      final weekNumber = _weekOfYear(tx.createdAt);
      weekTotals[weekNumber] = (weekTotals[weekNumber] ?? 0) + tx.amount;
    }

    final sorted = weekTotals.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return sorted.map((e) => e.value).toList();
  }

  int _weekOfYear(DateTime date) {
    final firstDay = DateTime(date.year, 1, 1);
    final days = date.difference(firstDay).inDays;
    return (days / 7).ceil();
  }
}
