import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/features/reports/domain/engines/report_engine.dart';
import 'package:ledgerly/features/core_data/domain/models/transaction.dart';

void main() {
  group('ReportEngine', () {
    late ReportEngine engine;

    setUp(() {
      engine = ReportEngine();
    });

    Transaction createTransaction({
      required String id,
      required double amount,
      TransactionType type = TransactionType.expense,
      String categoryId = 'cat1',
      DateTime? createdAt,
      TransactionStatus status = TransactionStatus.confirmed,
    }) {
      return Transaction(
        id: id,
        amount: amount,
        type: type,
        categoryId: categoryId,
        accountId: 'acc1',
        source: TransactionSource.manual,
        status: status,
        createdAt: createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
        userId: 'user1',
      );
    }

    group('generateTrend', () {
      test('should calculate totals correctly', () {
        final now = DateTime.now();
        final start = DateTime(now.year, now.month, 1);
        final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

        final transactions = [
          createTransaction(id: '1', amount: 100, type: TransactionType.expense, createdAt: now),
          createTransaction(id: '2', amount: 200, type: TransactionType.income, createdAt: now),
          createTransaction(id: '3', amount: 50, type: TransactionType.expense, createdAt: now),
        ];

        final trend = engine.generateTrend(transactions, start, end);
        expect(trend.totalExpense, 150.0);
        expect(trend.totalIncome, 200.0);
        expect(trend.balance, 50.0);
      });

      test('should ignore pending transactions', () {
        final now = DateTime.now();
        final start = DateTime(now.year, now.month, 1);
        final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

        final transactions = [
          createTransaction(id: '1', amount: 100, createdAt: now),
          createTransaction(id: '2', amount: 200, createdAt: now, status: TransactionStatus.pending),
        ];

        final trend = engine.generateTrend(transactions, start, end);
        expect(trend.totalExpense, 100.0);
      });
    });

    group('generateCategoryStats', () {
      test('should calculate category percentages', () {
        final transactions = [
          createTransaction(id: '1', amount: 100, categoryId: 'cat1'),
          createTransaction(id: '2', amount: 300, categoryId: 'cat2'),
          createTransaction(id: '3', amount: 100, categoryId: 'cat1'),
        ];

        final categoryNames = {'cat1': '餐饮', 'cat2': '交通'};
        final categoryIcons = {'cat1': '🍜', 'cat2': '🚗'};

        final stats = engine.generateCategoryStats(
          transactions,
          categoryNames,
          categoryIcons,
        );

        expect(stats, hasLength(2));
        expect(stats.first.amount, 300.0); // cat2 has 300, sorted desc
        expect(stats.last.amount, 200.0); // cat1 has 200 (100+100)
      });
    });

    group('generateInsights', () {
      test('should detect spending increase', () {
        final now = DateTime.now();
        final currentMonth = [
          createTransaction(id: '1', amount: 500, createdAt: now),
          createTransaction(id: '2', amount: 500, createdAt: now),
        ];
        final lastMonth = [
          createTransaction(id: '3', amount: 300, createdAt: now.subtract(Duration(days: 30))),
        ];

        final insights = engine.generateInsights(
          currentMonth: currentMonth,
          lastMonth: lastMonth,
          budgetTotal: 2000,
          currentSpent: 1000,
        );

        expect(insights, isNotEmpty);
        expect(insights.first.type, InsightType.increase);
      });

      test('should detect overspend', () {
        final now = DateTime.now();
        final currentMonth = [
          createTransaction(id: '1', amount: 1200, createdAt: now),
        ];
        final lastMonth = [
          createTransaction(id: '2', amount: 800, createdAt: now.subtract(Duration(days: 30))),
        ];

        final insights = engine.generateInsights(
          currentMonth: currentMonth,
          lastMonth: lastMonth,
          budgetTotal: 1000,
          currentSpent: 1200,
        );

        final overspendInsight = insights.where((i) => i.type == InsightType.overspend);
        expect(overspendInsight, isNotEmpty);
      });
    });
  });
}
