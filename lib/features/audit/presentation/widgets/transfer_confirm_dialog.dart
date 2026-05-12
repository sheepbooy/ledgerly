import 'package:flutter/material.dart';

import '../../../core_data/domain/models/transaction.dart';
import '../../../core_data/domain/repositories/transaction_repository.dart';
import '../../../core_data/domain/repositories/account_repository.dart';
import '../../domain/engines/audit_engine.dart';
import '../../domain/services/audit_service.dart';
import '../../../../core/di/injection.dart';

class TransferConfirmDialog extends StatelessWidget {
  final Transaction expense;
  final Transaction income;

  const TransferConfirmDialog({
    super.key,
    required this.expense,
    required this.income,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.swap_horiz, color: Colors.blue),
          SizedBox(width: 8),
          Text('确认转账'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('检测到疑似转账记录：',
                style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),

            // 支出记录
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.arrow_upward, color: Colors.red, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('支出 ¥${expense.amount.toStringAsFixed(2)}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, color: Colors.red)),
                        Text(
                          '${expense.merchant ?? ''} · '
                          '${expense.createdAt.hour.toString().padLeft(2, '0')}:'
                          '${expense.createdAt.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: Icon(Icons.arrow_downward, color: Colors.grey),
              ),
            ),

            // 收入记录
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.arrow_downward, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('收入 ¥${income.amount.toStringAsFixed(2)}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, color: Colors.green)),
                        Text(
                          '${income.merchant ?? ''} · '
                          '${income.createdAt.hour.toString().padLeft(2, '0')}:'
                          '${income.createdAt.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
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
        TextButton(
          onPressed: () async {
            Navigator.of(context).pop();
            await _rejectAsNotTransfer(context);
          },
          child: const Text('不是转账'),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.of(context).pop();
            await _confirmTransfer(context);
          },
          child: const Text('确认转账'),
        ),
      ],
    );
  }

  Future<void> _confirmTransfer(BuildContext context) async {
    final service = AuditService(
      getIt<TransactionRepository>(),
      getIt<AccountRepository>(),
      AuditEngine(),
    );
    try {
      await service.confirmTransfer(expense.id, income.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已确认为转账')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('操作失败: $e')),
        );
      }
    }
  }

  Future<void> _rejectAsNotTransfer(BuildContext context) async {
    final service = AuditService(
      getIt<TransactionRepository>(),
      getIt<AccountRepository>(),
      AuditEngine(),
    );
    try {
      await service.approveRecord(expense.id);
      await service.approveRecord(income.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已标记为非转账')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('操作失败: $e')),
        );
      }
    }
  }
}
