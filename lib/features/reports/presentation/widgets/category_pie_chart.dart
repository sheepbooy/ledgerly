import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../domain/engines/report_engine.dart';

class CategoryPieChart extends StatefulWidget {
  final List<CategoryStat> stats;

  const CategoryPieChart({super.key, required this.stats});

  @override
  State<CategoryPieChart> createState() => _CategoryPieChartState();
}

class _CategoryPieChartState extends State<CategoryPieChart> {
  int _touchedIndex = -1;

  static const _colors = [
    Color(0xFFFF5722),
    Color(0xFF2196F3),
    Color(0xFFE91E63),
    Color(0xFF4CAF50),
    Color(0xFF9C27B0),
    Color(0xFFFF9800),
    Color(0xFF00BCD4),
    Color(0xFF795548),
    Color(0xFFFFC107),
    Color(0xFF607D8B),
  ];

  @override
  Widget build(BuildContext context) {
    if (widget.stats.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('暂无支出数据')),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '分类占比',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: PieChart(
                      PieChartData(
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            setState(() {
                              if (!event.isInterestedForInteractions ||
                                  response == null ||
                                  response.touchedSection == null) {
                                _touchedIndex = -1;
                                return;
                              }
                              _touchedIndex =
                                  response.touchedSection!.touchedSectionIndex;
                            });
                          },
                        ),
                        sections: _buildSections(),
                        centerSpaceRadius: 40,
                        sectionsSpace: 2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: _buildLegend(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _buildSections() {
    final displayStats = widget.stats.take(8).toList();
    final otherAmount = widget.stats.length > 8
        ? widget.stats.skip(8).fold<double>(0, (sum, s) => sum + s.amount)
        : 0.0;
    final totalAmount =
        widget.stats.fold<double>(0, (sum, s) => sum + s.amount);

    final sections = <PieChartSectionData>[];

    for (int i = 0; i < displayStats.length; i++) {
      final isTouched = i == _touchedIndex;
      final radius = isTouched ? 60.0 : 50.0;

      sections.add(PieChartSectionData(
        color: _colors[i % _colors.length],
        value: displayStats[i].amount,
        title: isTouched ? '${displayStats[i].percentage.toStringAsFixed(1)}%' : '',
        radius: radius,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ));
    }

    if (otherAmount > 0) {
      final otherPct = totalAmount > 0 ? otherAmount / totalAmount * 100 : 0;
      final isTouched = displayStats.length == _touchedIndex;
      sections.add(PieChartSectionData(
        color: Colors.grey,
        value: otherAmount,
        title: isTouched ? '${otherPct.toStringAsFixed(1)}%' : '',
        radius: isTouched ? 60.0 : 50.0,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ));
    }

    return sections;
  }

  Widget _buildLegend() {
    final displayStats = widget.stats.take(8).toList();
    final items = <Widget>[];

    for (int i = 0; i < displayStats.length; i++) {
      items.add(_legendItem(
        _colors[i % _colors.length],
        '${displayStats[i].categoryIcon} ${displayStats[i].categoryName}',
        displayStats[i].percentage,
      ));
    }

    if (widget.stats.length > 8) {
      final otherPct = widget.stats.skip(8).fold<double>(0, (sum, s) => sum + s.percentage);
      items.add(_legendItem(Colors.grey, '其他', otherPct));
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: items,
      ),
    );
  }

  Widget _legendItem(Color color, String label, double percentage) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 11),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '${percentage.toStringAsFixed(0)}%',
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
