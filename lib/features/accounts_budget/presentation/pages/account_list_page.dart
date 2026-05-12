import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core_data/domain/models/account.dart';
import '../bloc/account_budget_bloc.dart';
import '../widgets/transfer_dialog.dart';
import '../pages/budget_settings_page.dart';
import '../pages/budget_progress_page.dart';
import '../../../../core/utils/icon_helper.dart';

class AccountListPage extends StatefulWidget {
  final String userId;
  final VoidCallback? onRefresh;

  const AccountListPage({super.key, required this.userId, this.onRefresh});

  @override
  State<AccountListPage> createState() => _AccountListPageState();
}

class _AccountListPageState extends State<AccountListPage> {
  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  void _loadAccounts() {
    context.read<AccountBudgetBloc>().add(AccountsLoad());
  }

  /// 供外部调用刷新
  void refresh() => _loadAccounts();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('账户管理'),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_balance),
            tooltip: '预算设置',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BudgetSettingsPage(userId: widget.userId),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.pie_chart_outline),
            tooltip: '预算进度',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const BudgetProgressPage(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            tooltip: '转账',
            onPressed: () => _showTransferDialog(context),
          ),
        ],
      ),
      body: BlocConsumer<AccountBudgetBloc, AccountBudgetState>(
        listener: (context, state) {
          if (state is AccountBudgetSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          } else if (state is AccountBudgetError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          }
        },
        builder: (context, state) {
          if (state is AccountBudgetLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is AccountsLoaded) {
            if (state.accounts.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.account_balance_wallet, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text('还没有账户', style: TextStyle(fontSize: 18)),
                    SizedBox(height: 8),
                    Text('点击右下角添加账户', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              );
            }

            // 计算总资产
            double totalBalance = 0;
            for (final account in state.accounts) {
              if (!account.isArchived) {
                totalBalance += account.balance;
              }
            }

            return Column(
              children: [
                // 总资产卡片
                Card(
                  margin: const EdgeInsets.all(16),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text(
                          '总资产',
                          style: TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '¥${totalBalance.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${state.accounts.where((a) => !a.isArchived).length} 个账户',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),

                // 账户列表
                Expanded(
                  child: ListView.builder(
                    itemCount: state.accounts.length,
                    itemBuilder: (context, index) {
                      final account = state.accounts[index];
                      return _AccountTile(
                        account: account,
                        onTap: () => _showEditDialog(context, account),
                        onArchive: () {
                          context.read<AccountBudgetBloc>().add(
                            AccountArchive(id: account.id),
                          );
                        },
                        onDelete: () {
                          _showDeleteConfirm(context, account);
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          }

          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'account_fab',
        onPressed: () => _showAddDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddDialog(BuildContext pageContext) {
    final nameController = TextEditingController();
    AccountType selectedType = AccountType.bank;
    final balanceController = TextEditingController(text: '0');

    showDialog(
      context: pageContext,
      builder: (dialogContext) => AlertDialog(
        title: const Text('添加账户'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: '账户名称',
                hintText: '例如：招商银行',
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<AccountType>(
              initialValue: selectedType,
              decoration: const InputDecoration(labelText: '账户类型'),
              items: AccountType.values.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(_getAccountTypeName(type)),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) selectedType = value;
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: balanceController,
              decoration: const InputDecoration(
                labelText: '初始余额',
                prefixText: '¥',
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              final balance = double.tryParse(balanceController.text) ?? 0;
              if (name.isNotEmpty) {
                pageContext.read<AccountBudgetBloc>().add(AccountAdd(
                  name: name,
                  type: selectedType,
                  userId: widget.userId,
                  initialBalance: balance,
                ));
                Navigator.pop(dialogContext);
              }
            },
            child: const Text('添加'),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext pageContext, Account account) {
    final nameController = TextEditingController(text: account.name);

    showDialog(
      context: pageContext,
      builder: (dialogContext) => AlertDialog(
        title: const Text('编辑账户'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(labelText: '账户名称'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                pageContext.read<AccountBudgetBloc>().add(AccountUpdate(
                  account: account.copyWith(name: name),
                ));
                Navigator.pop(dialogContext);
              }
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  void _showTransferDialog(BuildContext pageContext) async {
    final result = await showDialog(
      context: pageContext,
      builder: (_) => const TransferDialog(),
    );
    if (result == true && pageContext.mounted) {
      pageContext.read<AccountBudgetBloc>().add(AccountsLoad());
    }
  }

  void _showDeleteConfirm(BuildContext pageContext, Account account) {
    showDialog(
      context: pageContext,
      builder: (dialogContext) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除账户"${account.name}"吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              pageContext.read<AccountBudgetBloc>().add(
                AccountDelete(id: account.id),
              );
              Navigator.pop(dialogContext);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  String _getAccountTypeName(AccountType type) {
    switch (type) {
      case AccountType.bank:
        return '银行卡';
      case AccountType.cash:
        return '现金';
      case AccountType.alipay:
        return '支付宝';
      case AccountType.wechat:
        return '微信';
      case AccountType.credit:
        return '信用卡';
      case AccountType.invest:
        return '投资账户';
      case AccountType.lend:
        return '借出';
      case AccountType.borrow:
        return '借入';
      case AccountType.stored:
        return '储值卡';
      case AccountType.custom:
        return '自定义';
    }
  }
}

class _AccountTile extends StatelessWidget {
  final Account account;
  final VoidCallback onTap;
  final VoidCallback onArchive;
  final VoidCallback onDelete;

  const _AccountTile({
    required this.account,
    required this.onTap,
    required this.onArchive,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final balanceColor = account.balance >= 0 ? Colors.green : Colors.red;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: account.isArchived ? Colors.grey : Colors.blue,
          child: Icon(getMaterialIcon(account.icon), color: Colors.white, size: 20),
        ),
        title: Text(
          account.name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: account.isArchived ? Colors.grey : null,
          ),
        ),
        subtitle: Text(
          _getAccountTypeName(account.type),
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '¥${account.balance.toStringAsFixed(2)}',
              style: TextStyle(
                color: balanceColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            if (account.isDefault)
              const Text(
                '默认',
                style: TextStyle(fontSize: 10, color: Colors.blue),
              ),
          ],
        ),
        onTap: onTap,
        onLongPress: () {
          showModalBottomSheet(
            context: context,
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!account.isArchived)
                  ListTile(
                    leading: const Icon(Icons.archive),
                    title: const Text('归档'),
                    onTap: () {
                      Navigator.pop(context);
                      onArchive();
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: const Text('删除', style: TextStyle(color: Colors.red)),
                  onTap: () {
                    Navigator.pop(context);
                    onDelete();
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _getAccountTypeName(AccountType type) {
    switch (type) {
      case AccountType.bank:
        return '银行卡';
      case AccountType.cash:
        return '现金';
      case AccountType.alipay:
        return '支付宝';
      case AccountType.wechat:
        return '微信';
      case AccountType.credit:
        return '信用卡';
      case AccountType.invest:
        return '投资账户';
      case AccountType.lend:
        return '借出';
      case AccountType.borrow:
        return '借入';
      case AccountType.stored:
        return '储值卡';
      case AccountType.custom:
        return '自定义';
    }
  }
}
