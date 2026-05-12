import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/features/reports/domain/engines/report_engine.dart';
import 'package:ledgerly/features/reports/presentation/widgets/trend_line_chart.dart';
import 'package:ledgerly/features/reports/presentation/widgets/category_pie_chart.dart';
import 'package:ledgerly/features/reports/presentation/widgets/date_range_picker.dart';

void main() {
  group('TrendLineChart', () {
    testWidgets('should show empty state when no data', (tester) async {
      const trendData = TrendData(
        days: [],
        totalIncome: 0,
        totalExpense: 0,
        balance: 0,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: TrendLineChart(trendData: trendData)),
        ),
      );

      expect(find.text('暂无数据'), findsOneWidget);
    });

    testWidgets('should render chart with data', (tester) async {
      final now = DateTime.now();
      final trendData = TrendData(
        days: [
          DayData(date: now.subtract(const Duration(days: 2)), income: 100, expense: 50),
          DayData(date: now.subtract(const Duration(days: 1)), income: 200, expense: 80),
          DayData(date: now, income: 150, expense: 120),
        ],
        totalIncome: 450,
        totalExpense: 250,
        balance: 200,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: TrendLineChart(trendData: trendData))),
        ),
      );

      expect(find.text('收支趋势'), findsOneWidget);
      expect(find.text('收入'), findsOneWidget);
      expect(find.text('支出'), findsOneWidget);
    });
  });

  group('CategoryPieChart', () {
    testWidgets('should show empty state when no stats', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: CategoryPieChart(stats: [])),
        ),
      );

      expect(find.text('暂无支出数据'), findsOneWidget);
    });

    testWidgets('should render pie chart with data', (tester) async {
      final stats = [
        const CategoryStat(
          categoryId: '1',
          categoryName: '餐饮',
          categoryIcon: '🍜',
          amount: 500,
          percentage: 50,
          count: 10,
        ),
        const CategoryStat(
          categoryId: '2',
          categoryName: '交通',
          categoryIcon: '🚗',
          amount: 300,
          percentage: 30,
          count: 5,
        ),
        const CategoryStat(
          categoryId: '3',
          categoryName: '购物',
          categoryIcon: '🛒',
          amount: 200,
          percentage: 20,
          count: 3,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: CategoryPieChart(stats: stats))),
        ),
      );

      expect(find.text('分类占比'), findsOneWidget);
      expect(find.textContaining('餐饮'), findsOneWidget);
      expect(find.textContaining('交通'), findsOneWidget);
      expect(find.textContaining('购物'), findsOneWidget);
    });

    testWidgets('should group excess categories as "其他"', (tester) async {
      final stats = List.generate(
        10,
        (i) => CategoryStat(
          categoryId: 'cat$i',
          categoryName: '分类$i',
          categoryIcon: '📦',
          amount: (10 - i) * 100.0,
          percentage: (10 - i) * 10.0 / 5.5,
          count: i + 1,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: CategoryPieChart(stats: stats))),
        ),
      );

      expect(find.text('其他'), findsOneWidget);
    });
  });

  group('DateRangePickerWidget', () {
    testWidgets('should show preset chips', (tester) async {
      final now = DateTime.now();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DateRangePickerWidget(
              initialStart: DateTime(now.year, now.month, 1),
              initialEnd: now,
              onRangeChanged: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('本周'), findsOneWidget);
      expect(find.text('本月'), findsOneWidget);
      expect(find.text('上月'), findsOneWidget);
      expect(find.text('近3月'), findsOneWidget);
      expect(find.text('今年'), findsOneWidget);
      expect(find.text('自定义'), findsOneWidget);
    });

    testWidgets('should call onRangeChanged when preset tapped', (tester) async {
      final now = DateTime.now();
      DateTimeRange? received;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DateRangePickerWidget(
              initialStart: DateTime(now.year, now.month, 1),
              initialEnd: now,
              onRangeChanged: (range) => received = range,
            ),
          ),
        ),
      );

      await tester.tap(find.text('本周'));
      await tester.pumpAndSettle();

      expect(received, isNotNull);
      expect(received!.start.weekday, DateTime.monday);
    });
  });
}
