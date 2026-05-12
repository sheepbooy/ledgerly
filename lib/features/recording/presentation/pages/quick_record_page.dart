import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core_data/domain/models/transaction.dart';
import '../../../core_data/domain/models/account.dart';
import '../../../core_data/domain/repositories/account_repository.dart';
import '../../../core_data/domain/repositories/category_repository.dart';
import '../../../core_data/domain/repositories/transaction_repository.dart';
import '../../data/nlp/nlp_engine.dart';
import '../../../voice/data/voice_input_service.dart';
import '../../../../core/di/injection.dart';

class QuickRecordPage extends StatefulWidget {
  final String userId;

  const QuickRecordPage({super.key, required this.userId});

  @override
  State<QuickRecordPage> createState() => _QuickRecordPageState();
}

class _QuickRecordPageState extends State<QuickRecordPage> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  List<Account> _accounts = [];
  String? _selectedAccountId;
  ParseResult? _previewResult;
  final _voiceService = VoiceInputService();
  bool _isVoiceListening = false;
  StreamSubscription<VoiceInputResult>? _voiceSub;

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
    _loadAccounts();
    _initVoice();
  }

  Future<void> _initVoice() async {
    await _voiceService.initialize();
    _voiceSub = _voiceService.results.listen((result) {
      if (mounted && result.text.isNotEmpty) {
        setState(() {
          _controller.text = result.text;
          _isVoiceListening = false;
        });
        final nlp = NlpEngine();
        final parsed = nlp.parse(result.text);
        setState(() => _previewResult = parsed);
      }
    });
  }

  Future<void> _loadAccounts() async {
    final accs = await getIt<AccountRepository>().getAll();
    if (mounted) {
      setState(() {
        _accounts = accs;
        if (_accounts.isNotEmpty && _selectedAccountId == null) {
          _selectedAccountId = _accounts.first.id;
        }
      });
    }
  }

  @override
  void dispose() {
    _voiceSub?.cancel();
    _voiceService.dispose();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _toggleVoice() async {
    if (!_voiceService.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('语音输入不可用')),
      );
      return;
    }

    if (_isVoiceListening) {
      await _voiceService.stopListening();
      setState(() => _isVoiceListening = false);
    } else {
      setState(() => _isVoiceListening = true);
      await _voiceService.startListening();
    }
  }

  void _onSubmit() {
    final input = _controller.text.trim();
    if (input.isEmpty) return;

    _submitDirectly(input);
  }

  Future<void> _submitDirectly(String input) async {
    final nlp = NlpEngine();
    final parseResult = nlp.parse(input);
    if (parseResult.amount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('无法识别金额，请重新输入')),
      );
      return;
    }

    try {
      // 使用 NLP 解析的账户，或用户手动选择的账户
      String? accountId = _selectedAccountId;
      if (parseResult.accountId != null) {
        final matched = _accounts.where((a) => a.type.name == parseResult.accountId).firstOrNull;
        if (matched != null) accountId = matched.id;
      }

      // 创建交易记录
      final txRepo = getIt<TransactionRepository>();
      final catRepo = getIt<CategoryRepository>();
      final accRepo = getIt<AccountRepository>();

      // 匹配分类
      String categoryId = '';
      if (parseResult.categoryId != null) {
        final cats = await catRepo.getAll();
        final matched = cats.where((c) => c.name == parseResult.categoryId).firstOrNull;
        if (matched != null) categoryId = matched.id;
      }

      final now = DateTime.now();
      final transaction = Transaction(
        id: '',
        amount: parseResult.amount!,
        type: parseResult.type,
        categoryId: categoryId,
        accountId: accountId ?? '',
        merchant: parseResult.merchant,
        note: parseResult.note,
        source: TransactionSource.nlp,
        status: TransactionStatus.confirmed,
        createdAt: parseResult.time ?? now,
        updatedAt: now,
        userId: widget.userId,
      );

      final saved = await txRepo.create(transaction);

      // 更新账户余额
      if (accountId != null && accountId.isNotEmpty) {
        final delta = transaction.type == TransactionType.income
            ? transaction.amount
            : -transaction.amount;
        await accRepo.updateBalance(accountId, delta);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('记账成功！')),
        );
        Navigator.of(context).pop(saved);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('记账失败: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('快捷记账'),
        actions: [
          IconButton(
            icon: Icon(
              _isVoiceListening ? Icons.mic_off : Icons.mic,
              color: _isVoiceListening ? Colors.red : null,
            ),
            onPressed: _toggleVoice,
          ),
        ],
      ),
      body: SingleChildScrollView(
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
                      ),
                      maxLines: 2,
                      onChanged: (value) {
                        if (value.length > 3) {
                          final nlp = NlpEngine();
                          final result = nlp.parse(value);
                          setState(() => _previewResult = result);
                        } else {
                          setState(() => _previewResult = null);
                        }
                      },
                      onSubmitted: (_) => _onSubmit(),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 账户选择
            if (_accounts.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '选择账户',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      InputDecorator(
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: _accounts.any((a) => a.id == _selectedAccountId)
                                ? _selectedAccountId
                                : null,
                            hint: const Text('选择账户'),
                            items: _accounts
                                .map((a) => DropdownMenuItem(
                                      value: a.id,
                                      child: Text('${a.name}  ¥${a.balance.toStringAsFixed(2)}'),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() => _selectedAccountId = v),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // NLP解析预览
            if (_previewResult != null) ...[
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
                      _buildParseResult('金额', _previewResult!.amount != null
                          ? '¥${_previewResult!.amount!.toStringAsFixed(2)}'
                          : '未识别'),
                      _buildParseResult('类型', _previewResult!.type == TransactionType.income
                          ? '收入'
                          : '支出'),
                      _buildParseResult('分类', _previewResult!.categoryId ?? '未识别'),
                      _buildParseResult('商户', _previewResult!.merchant ?? '未识别'),
                      _buildParseResult('置信度', '${(_previewResult!.confidence * 100).toStringAsFixed(0)}%'),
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

            const SizedBox(height: 16),

            // 提交按钮
            ElevatedButton(
              onPressed: _onSubmit,
              child: const Text('确认记账'),
            ),
          ],
        ),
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
