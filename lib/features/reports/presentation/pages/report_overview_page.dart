import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../domain/engines/report_engine.dart';
import '../bloc/report_bloc.dart';

class ReportOverviewPage extends StatefulWidget {
  const ReportOverviewPage({super.key});

  @override
  State<ReportOverviewPage> createState() => _ReportOverviewPageState();
}

class _ReportOverviewPageState extends State<ReportOverviewPage> {
  late String _currentMonth;

  @override
  void initState() {
    super.initState();
    _currentMonth = DateFormat('yyyy-MM').format(DateTime.now());
    _loadData();
  }

  void _loadData() {
    context.read<ReportBloc>().add(ReportLoadOverview(month: _currentMonth));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('统计报表'),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download),
            onPressed: () {
              final now = DateTime.now();
              final start = DateTime(now.year, now.month, 1);
              final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
              context.read<ReportBloc>().add(
                ReportExportCsv(start: start, end: end),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<ReportBloc, ReportState>(
        listener: (context, state) {
          if (state is ReportExportSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('导出成功: ${state.filePath}')),
            );
          } else if (state is ReportError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          }
        },
        builder: (context, state) {
          if (state is ReportLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is ReportOverviewLoaded) {
            return _buildOverview(state.overview);
          }

          return const Center(child: Text('加载中...'));
        },
      ),
    );
  }

  Widget _buildOverview(MonthlyOverview overview) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 月份选择器
          _buildMonthSelector(),
          const SizedBox(height: 16),

          // 收支概览卡片
          _buildSummaryCard(overview),
          const SizedBox(height: 16),

          // 预算进度
          if (overview.budgetTotal > 0) ...[
            _buildBudgetProgress(overview),
            const SizedBox(height: 16),
          ],

          // 消费洞察
          _buildInsightsSection(),
          const SizedBox(height: 16),

          // 分类统计
          _buildCategoryStatsSection(),
        ],
      ),
    );
  }

  Widget _buildMonthSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () {
            final parts = _currentMonth.split('-');
            final year = int.parse(parts[0]);
            final month = int.parse(parts[1]);
            final prev = DateTime(year, month - 1);
            setState(() {
              _currentMonth = DateFormat('yyyy-MM').format(prev);
            });
            _loadData();
          },
        ),
        Text(
          _currentMonth,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () {
            final parts = _currentMonth.split('-');
            final year = int.parse(parts[0]);
            final month = int.parse(parts[1]);
            final next = DateTime(year, month + 1);
            setState(() {
              _currentMonth = DateFormat('yyyy-MM').format(next);
            });
            _loadData();
          },
        ),
      ],
    );
  }

  Widget _buildSummaryCard(MonthlyOverview overview) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              '${overview.month} 收支概览',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('收入', overview.totalIncome, Colors.green),
                _buildStatItem('支出', overview.totalExpense, Colors.red),
                _buildStatItem(
                  '结余',
                  overview.balance,
                  overview.balance >= 0 ? Colors.blue : Colors.orange,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '共 ${overview.transactionCount} 笔交易',
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, double amount, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.grey, fontSize: 14),
        ),
        const SizedBox(height: 4),
        Text(
          '¥${amount.toStringAsFixed(2)}',
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildBudgetProgress(MonthlyOverview overview) {
    final percentage = overview.budgetTotal > 0
        ? (overview.budgetUsed / overview.budgetTotal).clamp(0.0, 1.0)
        : 0.0;
    final color = percentage > 0.9
        ? Colors.red
        : percentage > 0.7
            ? Colors.orange
            : Colors.green;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '预算使用',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: percentage,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 10,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('已用: ¥${overview.budgetUsed.toStringAsFixed(2)}'),
                Text('预算: ¥${overview.budgetTotal.toStringAsFixed(2)}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightsSection() {
    return BlocBuilder<ReportBloc, ReportState>(
      buildWhen: (previous, current) => current is ReportInsightsLoaded,
      builder: (context, state) {
        if (state is ReportInsightsLoaded && state.insights.isNotEmpty) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '消费洞察',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...state.insights.map((insight) => ListTile(
                    leading: Icon(
                      _getInsightIcon(insight.type),
                      color: _getInsightColor(insight.type),
                    ),
                    title: Text(insight.title),
                    subtitle: Text(insight.description),
                    dense: true,
                  )),
                ],
              ),
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildCategoryStatsSection() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

    context.read<ReportBloc>().add(
      ReportLoadCategoryStats(start: start, end: end),
    );

    return BlocBuilder<ReportBloc, ReportState>(
      buildWhen: (previous, current) => current is ReportCategoryStatsLoaded,
      builder: (context, state) {
        if (state is ReportCategoryStatsLoaded) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '分类统计',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...state.stats.take(5).map((stat) => ListTile(
                    leading: Text(stat.categoryIcon, style: const TextStyle(fontSize: 24)),
                    title: Text(stat.categoryName),
                    subtitle: Text('${stat.count}笔'),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '¥${stat.amount.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${stat.percentage.toStringAsFixed(1)}%',
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  IconData _getInsightIcon(InsightType type) {
    switch (type) {
      case InsightType.increase:
        return Icons.trending_up;
      case InsightType.decrease:
        return Icons.trending_down;
      case InsightType.overspend:
        return Icons.warning;
      case InsightType.saving:
        return Icons.savings;
      case InsightType.trend:
        return Icons.show_chart;
    }
  }

  Color _getInsightColor(InsightType type) {
    switch (type) {
      case InsightType.increase:
        return Colors.red;
      case InsightType.decrease:
        return Colors.green;
      case InsightType.overspend:
        return Colors.orange;
      case InsightType.saving:
        return Colors.blue;
      case InsightType.trend:
        return Colors.purple;
    }
  }
}
