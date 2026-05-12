import 'package:flutter/material.dart';

import '../../../core_data/domain/models/budget.dart';
import '../../../core_data/domain/models/category.dart';
import '../../../core_data/domain/models/transaction.dart';
import '../../../core_data/domain/repositories/budget_repository.dart';
import '../../../core_data/domain/repositories/category_repository.dart';
import '../../domain/managers/budget_manager.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/icon_helper.dart';

class BudgetSettingsPage extends StatefulWidget {
  final String userId;

  const BudgetSettingsPage({super.key, required this.userId});

  @override
  State<BudgetSettingsPage> createState() => _BudgetSettingsPageState();
}

class _BudgetSettingsPageState extends State<BudgetSettingsPage> {
  late String _selectedMonth;
  List<Budget> _budgets = [];
  List<Category> _categories = [];
  bool _loading = true;

  // 模板存储（简单内存实现）
  static final List<Map<String, dynamic>> _templates = [];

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
    final budgets = await _manager.getBudgetsByMonth(_selectedMonth);
    final categories = await getIt<CategoryRepository>().getAll();
    if (mounted) {
      setState(() {
        _budgets = budgets;
        _categories = categories
            .where((c) => c.type == TransactionType.expense)
            .toList();
        _loading = false;
      });
    }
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
    final totalBudget = _budgets.where((b) => b.categoryId == null).firstOrNull;
    final categoryBudgets =
        _budgets.where((b) => b.categoryId != null).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('预算设置')),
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

                // 月度总预算
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('月度总预算',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                totalBudget != null
                                    ? '¥${totalBudget.amount.toStringAsFixed(0)}'
                                    : '未设置',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: totalBudget != null
                                      ? Colors.black
                                      : Colors.grey,
                                ),
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () => _editTotalBudget(totalBudget),
                              child: Text(totalBudget != null ? '修改' : '设置'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 分类预算
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('分类预算',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    TextButton.icon(
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('添加'),
                      onPressed: () => _editCategoryBudget(null),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                if (categoryBudgets.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text('暂无分类预算，点击上方添加',
                            style: TextStyle(color: Colors.grey)),
                      ),
                    ),
                  )
                else
                  ...categoryBudgets.map((budget) {
                    final cat = _categories
                        .where((c) => c.id == budget.categoryId)
                        .firstOrNull;
                    return Card(
                      child: ListTile(
                        leading: Icon(getMaterialIcon(cat?.icon ?? '📦'),
                            size: 24),
                        title: Text(cat?.name ?? '未知分类'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('¥${budget.amount.toStringAsFixed(0)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16)),
                            IconButton(
                              icon: const Icon(Icons.edit, size: 18),
                              onPressed: () => _editCategoryBudget(budget),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete,
                                  size: 18, color: Colors.red),
                              onPressed: () => _deleteBudget(budget),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                const SizedBox(height: 24),

                // 预算模板
                const Text('预算模板',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  icon: const Icon(Icons.save),
                  label: const Text('保存当前为模板'),
                  onPressed: _saveAsTemplate,
                ),
                const SizedBox(height: 8),
                if (_templates.isNotEmpty)
                  ..._templates.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final tpl = entry.value;
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.description),
                        title: Text(tpl['name'] as String),
                        subtitle: Text(
                            '总预算 ¥${(tpl['total'] as double).toStringAsFixed(0)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              onPressed: () => _applyTemplate(tpl),
                              child: const Text('应用'),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete,
                                  size: 18, color: Colors.red),
                              onPressed: () {
                                setState(() => _templates.removeAt(idx));
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
    );
  }

  Future<void> _editTotalBudget(Budget? existing) async {
    final controller = TextEditingController(
      text: existing?.amount.toStringAsFixed(0) ?? '',
    );
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('设置月度总预算'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: '预算金额',
            prefixText: '¥ ',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              final amount = double.tryParse(controller.text.trim());
              if (amount == null || amount <= 0) return;

              // 校验：总预算不能低于已设分类预算之和
              final categoryTotal = _budgets
                  .where((b) => b.categoryId != null)
                  .fold(0.0, (sum, b) => sum + b.amount);
              if (amount < categoryTotal) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: Text(
                      '月度总预算不能低于分类预算总和 ¥${categoryTotal.toStringAsFixed(0)}',
                    ),
                  ),
                );
                return;
              }

              Navigator.of(ctx).pop(amount);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );

    if (result != null) {
      await _manager.setMonthlyBudget(
        month: _selectedMonth,
        amount: result,
        userId: widget.userId,
      );
      _loadData();
    }
  }

  Future<void> _editCategoryBudget(Budget? existing) async {
    String? selectedCatId = existing?.categoryId;
    final controller = TextEditingController(
      text: existing?.amount.toStringAsFixed(0) ?? '',
    );

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing != null ? '修改分类预算' : '添加分类预算'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedCatId,
                decoration: const InputDecoration(
                  labelText: '分类',
                  border: OutlineInputBorder(),
                ),
                items: _categories
                    .where((c) =>
                        c.id == existing?.categoryId ||
                        !_budgets.any((b) => b.categoryId == c.id))
                    .map((c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.name),
                        ))
                    .toList(),
                onChanged: (v) =>
                    setDialogState(() => selectedCatId = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '预算金额',
                  prefixText: '¥ ',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                final amount = double.tryParse(controller.text.trim());
                if (selectedCatId == null || amount == null || amount <= 0) {
                  return;
                }

                // 校验：分类预算总和不能超过月度总预算
                final totalBudget = _budgets.where((b) => b.categoryId == null).firstOrNull;
                if (totalBudget != null) {
                  final otherCategoryTotal = _budgets
                      .where((b) => b.categoryId != null && b.id != existing?.id)
                      .fold(0.0, (sum, b) => sum + b.amount);
                  if (otherCategoryTotal + amount > totalBudget.amount) {
                    final remaining = totalBudget.amount - otherCategoryTotal;
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                        content: Text(
                          '分类预算总和不能超过月度总预算 ¥${totalBudget.amount.toStringAsFixed(0)}，'
                          '当前剩余可分配 ¥${remaining.toStringAsFixed(0)}',
                        ),
                      ),
                    );
                    return;
                  }
                }

                Navigator.of(ctx)
                    .pop({'categoryId': selectedCatId, 'amount': amount});
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      await _manager.setCategoryBudget(
        month: _selectedMonth,
        categoryId: result['categoryId'] as String,
        amount: result['amount'] as double,
        userId: widget.userId,
      );
      _loadData();
    }
  }

  Future<void> _deleteBudget(Budget budget) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('确定要删除这个分类预算吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _manager.deleteBudget(budget.id);
      _loadData();
    }
  }

  void _saveAsTemplate() {
    final nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('保存为模板'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: '模板名称',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                final totalBudget =
                    _budgets.where((b) => b.categoryId == null).firstOrNull;
                setState(() {
                  _templates.add({
                    'name': name,
                    'total': totalBudget?.amount ?? 0.0,
                    'categories': _budgets
                        .where((b) => b.categoryId != null)
                        .map((b) => {
                              'categoryId': b.categoryId,
                              'amount': b.amount,
                            })
                        .toList(),
                  });
                });
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('模板 "$name" 已保存')),
                );
              }
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  Future<void> _applyTemplate(Map<String, dynamic> template) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('应用模板'),
        content: Text('将覆盖 $_selectedMonth 的预算设置，确定吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final total = template['total'] as double;
    if (total > 0) {
      await _manager.setMonthlyBudget(
        month: _selectedMonth,
        amount: total,
        userId: widget.userId,
      );
    }

    final categories = template['categories'] as List<dynamic>;
    for (final cat in categories) {
      await _manager.setCategoryBudget(
        month: _selectedMonth,
        categoryId: cat['categoryId'] as String,
        amount: cat['amount'] as double,
        userId: widget.userId,
      );
    }

    _loadData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('模板已应用')),
      );
    }
  }
}
