import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core_data/domain/models/transaction.dart';
import '../bloc/audit_bloc.dart';

class AuditQueuePage extends StatefulWidget {
  const AuditQueuePage({super.key});

  @override
  State<AuditQueuePage> createState() => _AuditQueuePageState();
}

class _AuditQueuePageState extends State<AuditQueuePage> {
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    context.read<AuditBloc>().add(AuditLoadPending());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('审核队列'),
        actions: [
          if (_selectedIds.isNotEmpty) ...[
            IconButton(
              icon: const Icon(Icons.check_circle),
              tooltip: '批量确认',
              onPressed: () {
                context.read<AuditBloc>().add(
                  AuditBatchApprove(ids: _selectedIds.toList()),
                );
                setState(() => _selectedIds.clear());
              },
            ),
            IconButton(
              icon: const Icon(Icons.cancel),
              tooltip: '批量拒绝',
              onPressed: () {
                context.read<AuditBloc>().add(
                  AuditBatchReject(ids: _selectedIds.toList()),
                );
                setState(() => _selectedIds.clear());
              },
            ),
          ],
          IconButton(
            icon: const Icon(Icons.compare_arrows),
            tooltip: '查看重复',
            onPressed: () {
              // TODO: 导航到重复检测页面
            },
          ),
        ],
      ),
      body: BlocConsumer<AuditBloc, AuditState>(
        listener: (context, state) {
          if (state is AuditSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          } else if (state is AuditError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          }
        },
        builder: (context, state) {
          if (state is AuditLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is AuditPendingLoaded) {
            if (state.records.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle, size: 64, color: Colors.green),
                    SizedBox(height: 16),
                    Text(
                      '没有待审核记录',
                      style: TextStyle(fontSize: 18),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              itemCount: state.records.length,
              itemBuilder: (context, index) {
                final record = state.records[index];
                final isSelected = _selectedIds.contains(record.id);

                return _AuditRecordTile(
                  record: record,
                  isSelected: isSelected,
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedIds.remove(record.id);
                      } else {
                        _selectedIds.add(record.id);
                      }
                    });
                  },
                  onApprove: () {
                    context.read<AuditBloc>().add(
                      AuditApproveRecord(id: record.id),
                    );
                  },
                  onReject: () {
                    context.read<AuditBloc>().add(
                      AuditRejectRecord(id: record.id),
                    );
                  },
                  onConfirmTransfer: () {
                    // TODO: 选择配对的转账记录
                  },
                );
              },
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _AuditRecordTile extends StatelessWidget {
  final Transaction record;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onConfirmTransfer;

  const _AuditRecordTile({
    required this.record,
    required this.isSelected,
    required this.onTap,
    required this.onApprove,
    required this.onReject,
    required this.onConfirmTransfer,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = record.type == TransactionType.income;
    final amountColor = isIncome ? Colors.green : Colors.red;
    final amountPrefix = isIncome ? '+' : '-';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: isSelected ? Colors.blue.shade50 : null,
      child: ListTile(
        leading: Checkbox(
          value: isSelected,
          onChanged: (_) => onTap(),
        ),
        title: Text(
          record.merchant ?? record.note ?? '未知',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(DateFormat('yyyy-MM-dd HH:mm').format(record.createdAt)),
            if (record.note != null)
              Text(
                record.note!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.grey),
              ),
            Text(
              '来源: ${_getSourceName(record.source)}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$amountPrefix¥${record.amount.toStringAsFixed(2)}',
              style: TextStyle(
                color: amountColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.check, color: Colors.green, size: 20),
                  onPressed: onApprove,
                  tooltip: '确认',
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.red, size: 20),
                  onPressed: onReject,
                  tooltip: '拒绝',
                ),
              ],
            ),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }

  String _getSourceName(TransactionSource source) {
    switch (source) {
      case TransactionSource.manual:
        return '手动输入';
      case TransactionSource.nlp:
        return '智能解析';
      case TransactionSource.notification:
        return '通知自动';
    }
  }
}
