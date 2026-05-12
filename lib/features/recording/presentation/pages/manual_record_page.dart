import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core_data/domain/models/transaction.dart';
import '../../../core_data/domain/models/account.dart';
import '../../../core_data/domain/models/category.dart';
import '../../../core_data/domain/repositories/account_repository.dart';
import '../../../core_data/domain/repositories/category_repository.dart';
import '../../../core_data/domain/repositories/transaction_repository.dart';
import '../../domain/services/recording_service.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/icon_helper.dart';
import '../../data/nlp/nlp_engine.dart';

class ManualRecordPage extends StatefulWidget {
  final String userId;

  const ManualRecordPage({super.key, required this.userId});

  @override
  State<ManualRecordPage> createState() => _ManualRecordPageState();
}

class _ManualRecordPageState extends State<ManualRecordPage> {
  final _amountController = TextEditingController();
  final _merchantController = TextEditingController();
  final _noteController = TextEditingController();
  final _tagController = TextEditingController();

  TransactionType _type = TransactionType.expense;
  String? _selectedCategoryId;
  String? _selectedAccountId;
  String? _selectedToAccountId;
  DateTime _selectedDate = DateTime.now();
  final List<String> _tags = [];
  bool _saving = false;

  List<Category> _categories = [];
  List<Account> _accounts = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final cats = await getIt<CategoryRepository>().getAll();
    final accs = await getIt<AccountRepository>().getAll();
    if (mounted) {
      setState(() {
        _categories = cats;
        _accounts = accs;
        if (_accounts.isNotEmpty && _selectedAccountId == null) {
          _selectedAccountId = _accounts.first.id;
        }
      });
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入金额')),
      );
      return;
    }
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效金额')),
      );
      return;
    }
    if (_selectedAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请选择账户')),
      );
      return;
    }
    if (_type == TransactionType.transfer && _selectedToAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请选择转入账户')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final service = RecordingService(
        getIt<TransactionRepository>(),
        getIt<AccountRepository>(),
        getIt<CategoryRepository>(),
        NlpEngine(),
      );
      await service.manualRecord(
        amount: amount,
        type: _type,
        categoryId: _selectedCategoryId ?? '',
        accountId: _selectedAccountId!,
        toAccountId: _selectedToAccountId,
        merchant: _merchantController.text.trim().isEmpty
            ? null
            : _merchantController.text.trim(),
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
        tags: _tags,
        dateTime: _selectedDate,
        userId: widget.userId,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('记账成功！')),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('记账失败: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenseCategories =
        _categories.where((c) => c.type == TransactionType.expense).toList();
    final incomeCategories =
        _categories.where((c) => c.type == TransactionType.income).toList();
    final currentCategories =
        _type == TransactionType.income ? incomeCategories : expenseCategories;

    return Scaffold(
      appBar: AppBar(title: const Text('手动记账')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 类型选择
            SegmentedButton<TransactionType>(
              segments: const [
                ButtonSegment(
                  value: TransactionType.expense,
                  label: Text('支出'),
                  icon: Icon(Icons.arrow_upward, size: 16),
                ),
                ButtonSegment(
                  value: TransactionType.income,
                  label: Text('收入'),
                  icon: Icon(Icons.arrow_downward, size: 16),
                ),
                ButtonSegment(
                  value: TransactionType.transfer,
                  label: Text('转账'),
                  icon: Icon(Icons.swap_horiz, size: 16),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (v) => setState(() => _type = v.first),
            ),
            const SizedBox(height: 16),

            // 金额
            TextField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: '金额',
                prefixText: '¥ ',
                border: OutlineInputBorder(),
              ),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // 分类选择
            if (_type != TransactionType.transfer) ...[
              const Text('分类',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: currentCategories.map((cat) {
                  final selected = _selectedCategoryId == cat.id;
                  return ChoiceChip(
                    avatar: Icon(getMaterialIcon(cat.icon), size: 16),
                    label: Text(cat.name),
                    selected: selected,
                    onSelected: (_) =>
                        setState(() => _selectedCategoryId = cat.id),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],

            // 账户选择
            if (_accounts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              InputDecorator(
                decoration: InputDecoration(
                  labelText: _type == TransactionType.transfer ? '转出账户' : '账户',
                  border: const OutlineInputBorder(),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _accounts.any((a) => a.id == _selectedAccountId)
                        ? _selectedAccountId
                        : null,
                    hint: const Text('请选择账户'),
                    items: _accounts
                        .map((a) => DropdownMenuItem(
                              value: a.id,
                              child: Text('${a.name}  ¥${a.balance.toStringAsFixed(2)}'),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() {
                      _selectedAccountId = v;
                      // 转出账户变化时重置转入账户
                      if (_type == TransactionType.transfer) {
                        _selectedToAccountId = null;
                      }
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 转账目标账户
            if (_type == TransactionType.transfer) ...[
              if (_accounts.length < 2)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    '至少需要2个账户才能转账，请先添加账户',
                    style: TextStyle(color: Colors.orange),
                  ),
                )
              else
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: '转入账户',
                    border: OutlineInputBorder(),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _accounts.any((a) => a.id == _selectedToAccountId)
                          ? _selectedToAccountId
                          : null,
                      hint: const Text('请选择转入账户'),
                      items: _accounts
                          .where((a) => a.id != _selectedAccountId)
                          .map((a) => DropdownMenuItem(
                                value: a.id,
                                child: Text('${a.name}  ¥${a.balance.toStringAsFixed(2)}'),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedToAccountId = v),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
            ],

            // 商户
            TextField(
              controller: _merchantController,
              decoration: const InputDecoration(
                labelText: '商户（可选）',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // 备注
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: '备注（可选）',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),

            // 标签
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tagController,
                    decoration: const InputDecoration(
                      labelText: '添加标签',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (v) {
                      if (v.trim().isNotEmpty && !_tags.contains(v.trim())) {
                        setState(() {
                          _tags.add(v.trim());
                          _tagController.clear();
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.add_circle),
                  onPressed: () {
                    final v = _tagController.text.trim();
                    if (v.isNotEmpty && !_tags.contains(v)) {
                      setState(() {
                        _tags.add(v);
                        _tagController.clear();
                      });
                    }
                  },
                ),
              ],
            ),
            if (_tags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _tags
                    .map((t) => Chip(
                          label: Text(t),
                          onDeleted: () => setState(() => _tags.remove(t)),
                        ))
                    .toList(),
              ),
            ],
            const SizedBox(height: 16),

            // 日期时间
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today),
              title: Text(DateFormat('yyyy-MM-dd HH:mm').format(_selectedDate)),
              trailing: const Icon(Icons.edit),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 1)),
                );
                if (date != null && mounted) {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(_selectedDate),
                  );
                  if (mounted) {
                    setState(() {
                      _selectedDate = DateTime(
                        date.year,
                        date.month,
                        date.day,
                        time?.hour ?? _selectedDate.hour,
                        time?.minute ?? _selectedDate.minute,
                      );
                    });
                  }
                }
              },
            ),
            const SizedBox(height: 24),

            // 提交按钮
            ElevatedButton(
              onPressed: _saving ? null : _submit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _saving
                  ? const CircularProgressIndicator()
                  : const Text('确认记账', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}
