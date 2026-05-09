import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core_data/domain/models/transaction.dart';
import '../bloc/recording_bloc.dart';

class QuickRecordPage extends StatefulWidget {
  final String userId;

  const QuickRecordPage({super.key, required this.userId});

  @override
  State<QuickRecordPage> createState() => _QuickRecordPageState();
}

class _QuickRecordPageState extends State<QuickRecordPage> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSubmit() {
    final input = _controller.text.trim();
    if (input.isEmpty) return;

    context.read<RecordingBloc>().add(
      QuickRecordRequested(input: input, userId: widget.userId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('快捷记账'),
        actions: [
          IconButton(
            icon: const Icon(Icons.mic),
            onPressed: () {
              // TODO: 语音输入
            },
          ),
        ],
      ),
      body: BlocConsumer<RecordingBloc, RecordingState>(
        listener: (context, state) {
          if (state is RecordingSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('记账成功！')),
            );
            Navigator.of(context).pop(state.transaction);
          } else if (state is RecordingError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          }
        },
        builder: (context, state) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 输入框
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '输入记账内容',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _controller,
                          focusNode: _focusNode,
                          decoration: const InputDecoration(
                            hintText: '例如：午饭花了35块',
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 2,
                          onChanged: (value) {
                            if (value.length > 3) {
                              context.read<RecordingBloc>().add(
                                NlpPreviewRequested(input: value),
                              );
                            }
                          },
                          onSubmitted: (_) => _onSubmit(),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // NLP解析预览
                if (state is NlpPreviewReady) ...[
                  Card(
                    color: Colors.blue.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '智能解析结果',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildParseResult('金额', state.result.amount != null
                              ? '¥${state.result.amount!.toStringAsFixed(2)}'
                              : '未识别'),
                          _buildParseResult('类型', state.result.type == TransactionType.income
                              ? '收入'
                              : '支出'),
                          _buildParseResult('分类', state.result.categoryId ?? '未识别'),
                          _buildParseResult('账户', state.result.accountId ?? '未识别'),
                          _buildParseResult('商户', state.result.merchant ?? '未识别'),
                          _buildParseResult('置信度', '${(state.result.confidence * 100).toStringAsFixed(0)}%'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // 提示
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '输入示例',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text('• 午饭花了35块'),
                        Text('• 星巴克拿铁38元'),
                        Text('• 打车25'),
                        Text('• 工资收入8000'),
                        Text('• 在美团外卖花了50元'),
                      ],
                    ),
                  ),
                ),

                const Spacer(),

                // 提交按钮
                ElevatedButton(
                  onPressed: state is RecordingLoading ? null : _onSubmit,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: state is RecordingLoading
                      ? const CircularProgressIndicator()
                      : const Text(
                          '确认记账',
                          style: TextStyle(fontSize: 18),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildParseResult(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text(
              '$label：',
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          Text(value),
        ],
      ),
    );
  }
}
