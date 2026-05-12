import 'package:flutter/material.dart';

import '../../domain/managers/budget_manager.dart';
import '../../../core_data/domain/repositories/budget_repository.dart';
import '../../../core_data/domain/repositories/category_repository.dart';
import '../../../core_data/domain/models/category.dart';
import '../../../../core/di/injection.dart';

class BudgetProgressPage extends StatefulWidget {
  const BudgetProgressPage({super.key});

  @override
  State<BudgetProgressPage> createState() => _BudgetProgressPageState();
}

class _BudgetProgressPageState extends State<BudgetProgressPage> {
  late String _selectedMonth;
  List<BudgetStatus> _statuses = [];
  List<OverspendAlert> _overspends = [];
  List<OverspendAlert> _warnings = [];
  List<Category> _categories = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    _loadData();
  }

  BudgetManager get _manager =>
      BudgetManager(getIt<BudgetRepository>());

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final statuses = await _manager.getBudgetStatus(_selectedMonth);
    final overspends = await _manager.checkOverspend(_selectedMonth);
    final warnings = await _manager.getWarnings(_selectedMonth);
    final categories = await getIt<CategoryRepository>().getAll();
    if (mounted) {
      setState(() {
        _statuses = statuses;
        _overspends = overspends;
        _warnings = warnings;
        _categories = categories;
        _loading = false;
      });
    }
  }

  String _categoryName(String? categoryId) {
    if (categoryId == null) return '总预算';
    return _categories.where((c) => c.id == categoryId).firstOrNull?.name ?? '未分类';
  }

  String _categoryIcon(String? categoryId) {
    if (categoryId == null) return '📊';
    return _categories.where((c) => c.id == categoryId).firstOrNull?.icon ?? '📦';
  }

  void _changeMonth(int delta) {
    final parts = _selectedMonth.split('-');
    var year = int.parse(parts[0]);
    var month = int.parse(parts[1]) + delta;
    if (month < 1) {
      month = 12;
      year--;
    } else if (month > 12) {
      month = 1;
      year++;
    }
    setState(() {
      _selectedMonth = '$year-${month.toString().padLeft(2, '0')}';
    });
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final totalStatus =
        _statuses.where((s) => s.categoryId == null).firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('预算进度')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // 月份选择
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () => _changeMonth(-1),
                        ),
                        Text(
                          _selectedMonth,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right),
                          onPressed: () => _changeMonth(1),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 总预算进度
                if (totalStatus != null) _buildTotalCard(totalStatus),
                const SizedBox(height: 16),

                // 超支警告
                if (_overspends.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.warning,
                                color: Colors.red.shade700, size: 20),
                            const SizedBox(width: 8),
                            Text('超支警告',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red.shade700)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ..._overspends.map((a) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Text(
                                '${_categoryName(a.categoryId)}: 超支 ¥${a.overspendAmount.toStringAsFixed(0)}',
                                style: TextStyle(color: Colors.red.shade700),
                              ),
                            )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // 预警提醒
                if (_warnings.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outline,
                                color: Colors.orange.shade700, size: 20),
                            const SizedBox(width: 8),
                            Text('预算预警',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.orange.shade700)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ..._warnings.map((a) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Text(
                                '${_categoryName(a.categoryId)}: 已使用 ${(a.spentAmount / a.budgetAmount * 100).toStringAsFixed(0)}%',
                                style: TextStyle(color: Colors.orange.shade700),
                              ),
                            )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // 分类预算明细
                const Text('分类明细',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),

                if (_statuses.where((s) => s.categoryId != null).isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text('暂无分类预算',
                            style: TextStyle(color: Colors.grey)),
                      ),
                    ),
                  )
                else
                  ..._statuses
                      .where((s) => s.categoryId != null)
                      .map((s) => _buildCategoryCard(s)),
              ],
            ),
    );
  }

  Widget _buildTotalCard(BudgetStatus status) {
    final color = status.isOverspent
        ? Colors.red
        : status.isWarning
            ? Colors.orange
            : Colors.green;
    final progress = status.percentage.clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('总预算',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('¥${status.budgetAmount.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Text(
                  '已用 ¥${status.spentAmount.toStringAsFixed(0)} '
                  '(${(status.percentage * 100).toStringAsFixed(0)}%)',
                  style: TextStyle(color: color, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 12,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              status.isOverspent
                  ? '超支 ¥${(-status.remaining).toStringAsFixed(0)}'
                  : '剩余 ¥${status.remaining.toStringAsFixed(0)}',
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryCard(BudgetStatus status) {
    final color = status.isOverspent
        ? Colors.red
        : status.isWarning
            ? Colors.orange
            : Colors.green;
    final progress = status.percentage.clamp(0.0, 1.0);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${_categoryIcon(status.categoryId)} ${_categoryName(status.categoryId)}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  '¥${status.spentAmount.toStringAsFixed(0)} / ¥${status.budgetAmount.toStringAsFixed(0)}',
                  style: TextStyle(color: color, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${(status.percentage * 100).toStringAsFixed(0)}%',
                  style: TextStyle(fontSize: 12, color: color),
                ),
                if (status.isOverspent)
                  Text('超支',
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
