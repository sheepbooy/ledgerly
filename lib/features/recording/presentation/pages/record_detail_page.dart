import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core_data/domain/models/transaction.dart';
import '../../../core_data/domain/models/category.dart';
import '../../../core_data/domain/models/account.dart';
import '../../../core_data/domain/repositories/category_repository.dart';
import '../../../core_data/domain/repositories/account_repository.dart';
import '../../../core_data/domain/repositories/transaction_repository.dart';
import '../../domain/services/recording_service.dart';
import '../../../../core/di/injection.dart';
import '../../data/nlp/nlp_engine.dart';

class RecordDetailPage extends StatefulWidget {
  final Transaction transaction;

  const RecordDetailPage({super.key, required this.transaction});

  @override
  State<RecordDetailPage> createState() => _RecordDetailPageState();
}

class _RecordDetailPageState extends State<RecordDetailPage> {
  String _categoryName = '';
  String _accountName = '';

  // 编辑模式
  bool _editing = false;
  late TextEditingController _amountController;
  late TextEditingController _merchantController;
  late TextEditingController _noteController;
  TransactionType _editType = TransactionType.expense;
  String? _editCategoryId;
  String? _editAccountId;
  List<Category> _categories = [];
  List<Account> _accounts = [];

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    _amountController = TextEditingController(text: tx.amount.toStringAsFixed(2));
    _merchantController = TextEditingController(text: tx.merchant ?? '');
    _noteController = TextEditingController(text: tx.note ?? '');
    _editType = tx.type;
    _editCategoryId = tx.categoryId;
    _editAccountId = tx.accountId;
    _loadNames();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadNames() async {
    final cat = await getIt<CategoryRepository>().getById(widget.transaction.categoryId);
    final acc = await getIt<AccountRepository>().getById(widget.transaction.accountId);
    final cats = await getIt<CategoryRepository>().getAll();
    final accs = await getIt<AccountRepository>().getAll();
    if (mounted) {
      setState(() {
        _categoryName = cat?.name ?? '未分类';
        _accountName = acc?.name ?? '未知';
        _categories = cats;
        _accounts = accs;
      });
    }
  }

  String get _typeName {
    switch (_editType) {
      case TransactionType.income: return '收入';
      case TransactionType.expense: return '支出';
      case TransactionType.transfer: return '转账';
    }
  }

  String get _sourceName {
    switch (widget.transaction.source) {
      case TransactionSource.manual: return '手动记账';
      case TransactionSource.nlp: return '智能记账';
      case TransactionSource.notification: return '通知记账';
    }
  }

  String get _statusName {
    switch (widget.transaction.status) {
      case TransactionStatus.pending: return '待审核';
      case TransactionStatus.confirmed: return '已确认';
      case TransactionStatus.rejected: return '已拒绝';
    }
  }

  Color get _typeColor {
    switch (_editType) {
      case TransactionType.income: return Colors.green;
      case TransactionType.expense: return Colors.red;
      case TransactionType.transfer: return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.transaction;

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? '编辑记录' : '记录详情'),
        actions: [
          if (!_editing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => setState(() => _editing = true),
            ),
          if (_editing)
            TextButton(
              onPressed: _saveEdit,
              child: const Text('保存', style: TextStyle(color: Colors.white)),
            ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _editing ? _buildEditMode() : _buildViewMode(tx),
      ),
    );
  }

  Widget _buildViewMode(Transaction tx) {
    return Column(
      children: [
        // 金额卡片
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  '${tx.type == TransactionType.income ? '+' : '-'}¥${tx.amount.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: _typeColor,
                  ),
                ),
                const SizedBox(height: 8),
                Chip(
                  label: Text(_typeName),
                  backgroundColor: _typeColor.withValues(alpha: 0.1),
                  labelStyle: TextStyle(color: _typeColor),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 详情列表
        Card(
          child: Column(
            children: [
              _buildDetailRow('分类', _categoryName),
              _buildDetailRow('账户', _accountName),
              if (tx.merchant != null && tx.merchant!.isNotEmpty)
                _buildDetailRow('商户', tx.merchant!),
              if (tx.note != null && tx.note!.isNotEmpty)
                _buildDetailRow('备注', tx.note!),
              if (tx.tags.isNotEmpty)
                _buildDetailRow('标签', tx.tags.join(', ')),
              _buildDetailRow(
                '时间',
                DateFormat('yyyy-MM-dd HH:mm').format(tx.createdAt),
              ),
              _buildDetailRow('来源', _sourceName),
              _buildDetailRow('状态', _statusName),
              if (tx.auditNote != null && tx.auditNote!.isNotEmpty)
                _buildDetailRow('审核备注', tx.auditNote!),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEditMode() {
    final expenseCats = _categories.where((c) => c.type == TransactionType.expense).toList();
    final incomeCats = _categories.where((c) => c.type == TransactionType.income).toList();
    final currentCats = _editType == TransactionType.income ? incomeCats : expenseCats;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 类型选择
        SegmentedButton<TransactionType>(
          segments: const [
            ButtonSegment(value: TransactionType.expense, label: Text('支出')),
            ButtonSegment(value: TransactionType.income, label: Text('收入')),
            ButtonSegment(value: TransactionType.transfer, label: Text('转账')),
          ],
          selected: {_editType},
          onSelectionChanged: (v) => setState(() => _editType = v.first),
        ),
        const SizedBox(height: 16),

        // 金额
        TextField(
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: '金额',
            prefixText: '¥ ',
            border: OutlineInputBorder(),
          ),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),

        // 分类
        if (_editType != TransactionType.transfer) ...[
          const Text('分类', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: currentCats.map((cat) {
              final selected = _editCategoryId == cat.id;
              return ChoiceChip(
                label: Text(cat.name),
                selected: selected,
                onSelected: (_) => setState(() => _editCategoryId = cat.id),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
        ],

        // 账户
        if (_accounts.isNotEmpty)
          InputDecorator(
            decoration: InputDecoration(
              labelText: _editType == TransactionType.transfer ? '转出账户' : '账户',
              border: const OutlineInputBorder(),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: _accounts.any((a) => a.id == _editAccountId) ? _editAccountId : null,
                items: _accounts.map((a) => DropdownMenuItem(
                  value: a.id,
                  child: Text(a.name),
                )).toList(),
                onChanged: (v) => setState(() => _editAccountId = v),
              ),
            ),
          ),
        const SizedBox(height: 16),

        // 商户
        TextField(
          controller: _merchantController,
          decoration: const InputDecoration(
            labelText: '商户',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),

        // 备注
        TextField(
          controller: _noteController,
          decoration: const InputDecoration(
            labelText: '备注',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        const SizedBox(height: 24),

        // 保存按钮
        ElevatedButton(
          onPressed: _saveEdit,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: const Text('保存修改', style: TextStyle(fontSize: 18)),
        ),
        const SizedBox(height: 12),

        // 取消按钮
        OutlinedButton(
          onPressed: () => setState(() => _editing = false),
          child: const Text('取消编辑'),
        ),
      ],
    );
  }

  Future<void> _saveEdit() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效金额')),
      );
      return;
    }

    try {
      final service = RecordingService(
        getIt<TransactionRepository>(),
        getIt<AccountRepository>(),
        getIt<CategoryRepository>(),
        NlpEngine(),
      );
      await service.updateRecord(
        widget.transaction.id,
        amount: amount,
        type: _editType,
        categoryId: _editCategoryId,
        accountId: _editAccountId,
        merchant: _merchantController.text.trim().isEmpty
            ? null
            : _merchantController.text.trim(),
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('保存成功')),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    }
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('删除后无法恢复，确定要删除这条记录吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _delete();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  Future<void> _delete() async {
    try {
      final service = RecordingService(
        getIt<TransactionRepository>(),
        getIt<AccountRepository>(),
        getIt<CategoryRepository>(),
        NlpEngine(),
      );
      await service.deleteRecord(widget.transaction.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已删除')),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('删除失败: $e')),
        );
      }
    }
  }
}
