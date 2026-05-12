import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core_data/domain/models/transaction.dart';
import '../../../core_data/domain/models/account.dart';
import '../../../core_data/domain/models/category.dart';
import '../../../core_data/domain/repositories/transaction_repository.dart';
import '../../../core_data/domain/repositories/account_repository.dart';
import '../../../core_data/domain/repositories/category_repository.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/icon_helper.dart';
import 'record_detail_page.dart';

class RecordListPage extends StatefulWidget {
  const RecordListPage({super.key});

  @override
  State<RecordListPage> createState() => _RecordListPageState();
}

class _RecordListPageState extends State<RecordListPage> {
  List<Transaction> _transactions = [];
  List<Category> _categories = [];
  List<Account> _accounts = [];
  bool _loading = true;

  // 筛选条件
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;
  String? _filterCategoryId;
  String? _filterAccountId;
  TransactionType? _filterType;
  String _searchQuery = '';
  final _searchController = TextEditingController();
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final txs = await getIt<TransactionRepository>().getAll(
      startDate: _filterStartDate,
      endDate: _filterEndDate,
      categoryId: _filterCategoryId,
      accountId: _filterAccountId,
      type: _filterType,
      limit: 200,
    );
    final cats = await getIt<CategoryRepository>().getAll();
    final accs = await getIt<AccountRepository>().getAll();
    if (mounted) {
      setState(() {
        _transactions = txs;
        _categories = cats;
        _accounts = accs;
        _loading = false;
      });
    }
  }

  List<Transaction> get _filteredTransactions {
    if (_searchQuery.isEmpty) return _transactions;
    final q = _searchQuery.toLowerCase();
    return _transactions.where((tx) {
      return (tx.merchant?.toLowerCase().contains(q) ?? false) ||
          (tx.note?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  Map<String, List<Transaction>> get _groupedByDate {
    final map = <String, List<Transaction>>{};
    for (final tx in _filteredTransactions) {
      final key = DateFormat('yyyy-MM-dd').format(tx.createdAt);
      map.putIfAbsent(key, () => []).add(tx);
    }
    return map;
  }

  String _categoryName(String id) {
    return _categories.where((c) => c.id == id).firstOrNull?.name ?? '未分类';
  }

  IconData _categoryIconData(String id) {
    final emoji = _categories.where((c) => c.id == id).firstOrNull?.icon ?? '📦';
    return getMaterialIcon(emoji);
  }

  String _accountName(String id) {
    return _accounts.where((a) => a.id == id).firstOrNull?.name ?? '未知';
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _groupedByDate;
    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(
        title: _showSearch
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: '搜索商户或备注...',
                  border: InputBorder.none,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              )
            : const Text('全部记录'),
        actions: [
          IconButton(
            icon: Icon(_showSearch ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _searchQuery = '';
                  _searchController.clear();
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _filteredTransactions.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('没有记录', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: dates.length,
                  itemBuilder: (context, index) {
                    final date = dates[index];
                    final txs = grouped[date]!;
                    final totalIncome = txs
                        .where((t) => t.type == TransactionType.income)
                        .fold(0.0, (s, t) => s + t.amount);
                    final totalExpense = txs
                        .where((t) => t.type == TransactionType.expense)
                        .fold(0.0, (s, t) => s + t.amount);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(date,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey)),
                              Text(
                                '收 ${totalIncome.toStringAsFixed(2)}  支 ${totalExpense.toStringAsFixed(2)}',
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        ...txs.map((tx) => ListTile(
                              leading: CircleAvatar(
                                backgroundColor:
                                    tx.type == TransactionType.income
                                        ? Colors.green.shade100
                                        : tx.type == TransactionType.expense
                                            ? Colors.red.shade100
                                            : Colors.blue.shade100,
                                child: Icon(_categoryIconData(tx.categoryId),
                                    size: 20, color: Colors.white),
                              ),
                              title: Text(
                                  tx.merchant ?? tx.note ?? _categoryName(tx.categoryId)),
                              subtitle: Text(
                                '${_categoryName(tx.categoryId)} · ${_accountName(tx.accountId)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Text(
                                '${tx.type == TransactionType.income ? '+' : '-'}¥${tx.amount.toStringAsFixed(2)}',
                                style: TextStyle(
                                  color: tx.type == TransactionType.income
                                      ? Colors.green
                                      : Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              onTap: () async {
                                final result = await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        RecordDetailPage(transaction: tx),
                                  ),
                                );
                                if (result == true) _loadData();
                              },
                            )),
                      ],
                    );
                  },
                ),
    );
  }

  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('筛选条件',
                  style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),

              // 日期范围
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.date_range, size: 16),
                      label: Text(_filterStartDate != null
                          ? DateFormat('MM/dd').format(_filterStartDate!)
                          : '开始日期'),
                      onPressed: () async {
                        final d = await showDatePicker(
                          context: ctx,
                          initialDate:
                              _filterStartDate ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (d != null) {
                          setSheetState(() => _filterStartDate = d);
                        }
                      },
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text('~'),
                  ),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.date_range, size: 16),
                      label: Text(_filterEndDate != null
                          ? DateFormat('MM/dd').format(_filterEndDate!)
                          : '结束日期'),
                      onPressed: () async {
                        final d = await showDatePicker(
                          context: ctx,
                          initialDate: _filterEndDate ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (d != null) {
                          setSheetState(() => _filterEndDate = d);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 类型筛选
              SegmentedButton<TransactionType?>(
                segments: const [
                  ButtonSegment(value: null, label: Text('全部')),
                  ButtonSegment(
                      value: TransactionType.expense, label: Text('支出')),
                  ButtonSegment(
                      value: TransactionType.income, label: Text('收入')),
                  ButtonSegment(
                      value: TransactionType.transfer, label: Text('转账')),
                ],
                selected: {_filterType},
                onSelectionChanged: (v) =>
                    setSheetState(() => _filterType = v.first),
              ),
              const SizedBox(height: 12),

              // 分类筛选
              DropdownButtonFormField<String?>(
                initialValue: _filterCategoryId,
                decoration: const InputDecoration(
                  labelText: '分类',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('全部分类')),
                  ..._categories.map((c) => DropdownMenuItem(
                        value: c.id,
                        child: Text('${c.icon} ${c.name}'),
                      )),
                ],
                onChanged: (v) =>
                    setSheetState(() => _filterCategoryId = v),
              ),
              const SizedBox(height: 12),

              // 账户筛选
              DropdownButtonFormField<String?>(
                initialValue: _filterAccountId,
                decoration: const InputDecoration(
                  labelText: '账户',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('全部账户')),
                  ..._accounts.map((a) => DropdownMenuItem(
                        value: a.id,
                        child: Text('${a.icon} ${a.name}'),
                      )),
                ],
                onChanged: (v) =>
                    setSheetState(() => _filterAccountId = v),
              ),
              const SizedBox(height: 16),

              // 操作按钮
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setSheetState(() {
                          _filterStartDate = null;
                          _filterEndDate = null;
                          _filterCategoryId = null;
                          _filterAccountId = null;
                          _filterType = null;
                        });
                      },
                      child: const Text('重置'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _loadData();
                      },
                      child: const Text('应用'),
                    ),
                  ),
                ],
              ),
              SizedBox(height: MediaQuery.of(ctx).viewInsets.bottom),
            ],
          ),
        ),
      ),
    );
  }
}
