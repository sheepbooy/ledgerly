import 'package:flutter/material.dart';

import '../../../core_data/domain/models/transaction.dart';
import '../../../core_data/domain/repositories/transaction_repository.dart';
import '../../../core_data/domain/repositories/account_repository.dart';
import '../../domain/engines/audit_engine.dart';
import '../../domain/services/audit_service.dart';
import '../../../../core/di/injection.dart';

class DuplicateDetectionPage extends StatefulWidget {
  const DuplicateDetectionPage({super.key});

  @override
  State<DuplicateDetectionPage> createState() => _DuplicateDetectionPageState();
}

class _DuplicateDetectionPageState extends State<DuplicateDetectionPage> {
  List<DuplicateGroup> _duplicates = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDuplicates();
  }

  Future<void> _loadDuplicates() async {
    setState(() => _loading = true);
    final service = AuditService(
      getIt<TransactionRepository>(),
      getIt<AccountRepository>(),
      AuditEngine(),
    );
    final duplicates = await service.getDuplicates();
    if (mounted) {
      setState(() {
        _duplicates = duplicates;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('重复检测'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDuplicates,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _duplicates.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, size: 64, color: Colors.green),
                      SizedBox(height: 16),
                      Text('没有发现重复记录', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _duplicates.length,
                  itemBuilder: (context, index) {
                    final group = _duplicates[index];
                    return _buildDuplicateGroup(group);
                  },
                ),
    );
  }

  Widget _buildDuplicateGroup(DuplicateGroup group) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  group.type == DuplicateType.exact
                      ? Icons.content_copy
                      : Icons.compare_arrows,
                  color: Colors.orange,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  group.type == DuplicateType.exact
                      ? '完全重复 (${group.transactions.length}条)'
                      : '疑似重复 (${group.transactions.length}条)',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const Spacer(),
                Text(
                  '¥${group.transactions.first.amount.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.orange),
                ),
              ],
            ),
            const Divider(),
            ...group.transactions.map((tx) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tx.merchant ?? tx.note ?? '未知',
                                style: const TextStyle(fontSize: 14)),
                            Text(
                              '${tx.createdAt.month}/${tx.createdAt.day} '
                              '${tx.createdAt.hour.toString().padLeft(2, '0')}:'
                              '${tx.createdAt.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '¥${tx.amount.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: tx.status == TransactionStatus.pending
                              ? Colors.orange.shade100
                              : Colors.green.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          tx.status == TransactionStatus.pending ? '待审核' : '已确认',
                          style: TextStyle(
                            fontSize: 10,
                            color: tx.status == TransactionStatus.pending
                                ? Colors.orange.shade800
                                : Colors.green.shade800,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: () => _keepAll(group),
                  child: const Text('都是有效'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _mergeDuplicates(group),
                  child: const Text('合并重复'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _mergeDuplicates(DuplicateGroup group) async {
    final ids = group.transactions.map((t) => t.id).toList();
    final service = AuditService(
      getIt<TransactionRepository>(),
      getIt<AccountRepository>(),
      AuditEngine(),
    );
    try {
      await service.mergeDuplicates(ids);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已合并重复记录')),
        );
        _loadDuplicates();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('合并失败: $e')),
        );
      }
    }
  }

  Future<void> _keepAll(DuplicateGroup group) async {
    final service = AuditService(
      getIt<TransactionRepository>(),
      getIt<AccountRepository>(),
      AuditEngine(),
    );
    try {
      for (final tx in group.transactions) {
        if (tx.status == TransactionStatus.pending) {
          await service.approveRecord(tx.id);
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已全部保留')),
        );
        _loadDuplicates();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('操作失败: $e')),
        );
      }
    }
  }
}
