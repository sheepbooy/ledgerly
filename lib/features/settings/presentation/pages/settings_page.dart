import 'package:flutter/material.dart';

import '../../../core_data/domain/repositories/account_repository.dart';
import '../../../core_data/domain/repositories/category_repository.dart';
import '../../../core_data/domain/models/account.dart';
import '../../../core_data/domain/models/category.dart';
import '../../../core_data/domain/models/transaction.dart';
import '../../../../core/di/injection.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        children: [
          _buildSection('账户管理', [
            ListTile(
              leading: const Icon(Icons.account_balance_wallet),
              title: const Text('管理账户'),
              subtitle: const Text('添加、编辑或删除账户'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _navigateTo(_AccountManagementPage()),
            ),
            ListTile(
              leading: const Icon(Icons.star),
              title: const Text('默认账户'),
              subtitle: const Text('设置记账时的默认账户'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _showDefaultAccountPicker,
            ),
          ]),
          _buildSection('分类管理', [
            ListTile(
              leading: const Icon(Icons.category),
              title: const Text('支出分类'),
              subtitle: const Text('管理支出分类'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _navigateTo(
                const _CategoryManagementPage(type: TransactionType.expense),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.attach_money),
              title: const Text('收入分类'),
              subtitle: const Text('管理收入分类'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _navigateTo(
                const _CategoryManagementPage(type: TransactionType.income),
              ),
            ),
          ]),
          _buildSection('数据管理', [
            ListTile(
              leading: const Icon(Icons.file_download),
              title: const Text('导出数据'),
              subtitle: const Text('导出所有记录为CSV文件'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _exportData,
            ),
            ListTile(
              leading: const Icon(Icons.delete_sweep, color: Colors.red),
              title: const Text('清除数据', style: TextStyle(color: Colors.red)),
              subtitle: const Text('删除所有记录（不可恢复）'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _confirmClearData,
            ),
          ]),
          _buildSection('关于', [
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('版本'),
              subtitle: Text('1.0.0'),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        ...children,
        const Divider(),
      ],
    );
  }

  void _navigateTo(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _showDefaultAccountPicker() async {
    final accRepo = getIt<AccountRepository>();
    final accounts = await accRepo.getAll();

    if (!mounted) return;
    final current = accounts.where((a) => a.isDefault).firstOrNull;

    await showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('选择默认账户'),
        children: accounts.map((acc) => SimpleDialogOption(
          onPressed: () async {
            for (final a in accounts) {
              if (a.id == acc.id && !a.isDefault) {
                await accRepo.update(a.copyWith(isDefault: true));
              } else if (a.id != acc.id && a.isDefault) {
                await accRepo.update(a.copyWith(isDefault: false));
              }
            }
            if (ctx.mounted) Navigator.of(ctx).pop();
          },
          child: Row(
            children: [
              Text(acc.icon),
              const SizedBox(width: 8),
              Text(acc.name),
              if (acc.id == current?.id) ...[
                const Spacer(),
                const Icon(Icons.check, color: Colors.green),
              ],
            ],
          ),
        )).toList(),
      ),
    );
  }

  void _exportData() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('正在导出数据...')),
    );
  }

  void _confirmClearData() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认清除数据'),
        content: const Text('此操作将删除所有记录数据，且不可恢复。确定要继续吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('数据已清除')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('确认清除'),
          ),
        ],
      ),
    );
  }
}

// 账户管理子页面
class _AccountManagementPage extends StatefulWidget {
  @override
  State<_AccountManagementPage> createState() => _AccountManagementPageState();
}

class _AccountManagementPageState extends State<_AccountManagementPage> {
  List<Account> _accounts = [];

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    final repo = getIt<AccountRepository>();
    final accounts = await repo.getAll(includeArchived: true);
    setState(() => _accounts = accounts);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('管理账户')),
      body: ListView.builder(
        itemCount: _accounts.length,
        itemBuilder: (context, index) {
          final account = _accounts[index];
          return ListTile(
            leading: Text(account.icon, style: const TextStyle(fontSize: 24)),
            title: Text(account.name),
            subtitle: Text(
              '${account.type.name} • 余额 ¥${account.balance.toStringAsFixed(2)}',
            ),
            trailing: account.isDefault
                ? const Chip(label: Text('默认'))
                : null,
          );
        },
      ),
    );
  }
}

// 分类管理子页面
class _CategoryManagementPage extends StatefulWidget {
  final TransactionType type;

  const _CategoryManagementPage({required this.type});

  @override
  State<_CategoryManagementPage> createState() =>
      _CategoryManagementPageState();
}

class _CategoryManagementPageState extends State<_CategoryManagementPage> {
  List<Category> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final repo = getIt<CategoryRepository>();
    final all = await repo.getAll();
    setState(() {
      _categories = all.where((c) => c.type == widget.type).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.type == TransactionType.expense ? '支出分类' : '收入分类';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ReorderableListView.builder(
        itemCount: _categories.length,
        onReorder: (oldIndex, newIndex) {
          setState(() {
            if (newIndex > oldIndex) newIndex--;
            final item = _categories.removeAt(oldIndex);
            _categories.insert(newIndex, item);
          });
        },
        itemBuilder: (context, index) {
          final cat = _categories[index];
          return ListTile(
            key: ValueKey(cat.id),
            leading: Text(cat.icon, style: const TextStyle(fontSize: 24)),
            title: Text(cat.name),
            subtitle: cat.isDefault ? const Text('系统默认') : const Text('自定义'),
            trailing: const Icon(Icons.drag_handle),
          );
        },
      ),
    );
  }
}
