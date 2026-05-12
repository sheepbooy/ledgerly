import 'package:flutter/material.dart';

import '../../../core_data/domain/models/account.dart';
import '../../../core_data/domain/repositories/account_repository.dart';
import '../../../core_data/domain/repositories/transaction_repository.dart';
import '../../domain/managers/account_manager.dart';
import '../../../../core/di/injection.dart';

class TransferDialog extends StatefulWidget {
  const TransferDialog({super.key});

  @override
  State<TransferDialog> createState() => _TransferDialogState();
}

class _TransferDialogState extends State<TransferDialog> {
  List<Account> _accounts = [];
  String? _fromAccountId;
  String? _toAccountId;
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    final accs = await getIt<AccountRepository>().getAll();
    if (mounted) {
      setState(() {
        _accounts = accs;
        _loading = false;
        if (_accounts.length >= 2) {
          _fromAccountId = _accounts[0].id;
          _toAccountId = _accounts[1].id;
        }
      });
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效金额')),
      );
      return;
    }
    if (_fromAccountId == null || _toAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请选择转出和转入账户')),
      );
      return;
    }
    if (_fromAccountId == _toAccountId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('转出和转入账户不能相同')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final manager = AccountManager(
        getIt<AccountRepository>(),
        getIt<TransactionRepository>(),
      );
      await manager.transfer(
        fromAccountId: _fromAccountId!,
        toAccountId: _toAccountId!,
        amount: amount,
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('转账成功！')),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('转账失败: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('账户转账'),
      content: _loading
          ? const SizedBox(
              height: 100,
              child: Center(child: CircularProgressIndicator()),
            )
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 转出账户
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: '转出账户',
                      border: OutlineInputBorder(),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _accounts.any((a) => a.id == _fromAccountId)
                            ? _fromAccountId
                            : null,
                        hint: const Text('请选择'),
                        items: _accounts
                            .map((a) => DropdownMenuItem(
                                  value: a.id,
                                  child: Text(
                                      '${a.icon} ${a.name}  ¥${a.balance.toStringAsFixed(2)}'),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _fromAccountId = v),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // 交换按钮
                  IconButton(
                    icon: const Icon(Icons.swap_vert),
                    onPressed: () {
                      setState(() {
                        final temp = _fromAccountId;
                        _fromAccountId = _toAccountId;
                        _toAccountId = temp;
                      });
                    },
                  ),
                  const SizedBox(height: 8),

                  // 转入账户
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: '转入账户',
                      border: OutlineInputBorder(),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _accounts.any((a) => a.id == _toAccountId)
                            ? _toAccountId
                            : null,
                        hint: const Text('请选择'),
                        items: _accounts
                            .map((a) => DropdownMenuItem(
                                  value: a.id,
                                  child: Text(
                                      '${a.icon} ${a.name}  ¥${a.balance.toStringAsFixed(2)}'),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _toAccountId = v),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 金额
                  TextField(
                    controller: _amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: '转账金额',
                      prefixText: '¥ ',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 备注
                  TextField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      labelText: '备注（可选）',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('确认转账'),
        ),
      ],
    );
  }
}
