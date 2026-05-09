import 'package:uuid/uuid.dart';

import '../../../core_data/domain/models/transaction.dart';
import '../../../core_data/domain/models/account.dart';
import '../../../core_data/domain/repositories/transaction_repository.dart';
import '../../../core_data/domain/repositories/account_repository.dart';
import '../../../core_data/domain/repositories/category_repository.dart';
import '../../data/nlp/nlp_engine.dart';

class RecordingService {
  final TransactionRepository _transactionRepo;
  final AccountRepository _accountRepo;
  final CategoryRepository _categoryRepo;
  final NlpEngine _nlpEngine;
  final _uuid = const Uuid();

  RecordingService(
    this._transactionRepo,
    this._accountRepo,
    this._categoryRepo,
    this._nlpEngine,
  );

  /// 快捷记账（自然语言输入）
  Future<Transaction> quickRecord(String input, String userId) async {
    // 1. NLP解析
    final parseResult = _nlpEngine.parse(input);

    if (parseResult.amount == null) {
      throw Exception('无法识别金额，请重新输入');
    }

    // 2. 获取分类ID
    String categoryId = '';
    if (parseResult.categoryId != null) {
      final categories = await _categoryRepo.getAll();
      final matched = categories.where((c) => c.name == parseResult.categoryId).firstOrNull;
      if (matched != null) {
        categoryId = matched.id;
      }
    }

    // 3. 获取账户ID
    String accountId = '';
    if (parseResult.accountId != null) {
      final accounts = await _accountRepo.getAll();
      final matched = accounts.where((a) => a.type.name == parseResult.accountId).firstOrNull;
      if (matched != null) {
        accountId = matched.id;
      }
    }

    // 4. 创建交易记录
    final now = DateTime.now();
    final transaction = Transaction(
      id: _uuid.v4(),
      amount: parseResult.amount!,
      type: parseResult.type,
      categoryId: categoryId,
      accountId: accountId,
      merchant: parseResult.merchant,
      note: parseResult.note,
      source: TransactionSource.nlp,
      status: TransactionStatus.confirmed,
      createdAt: parseResult.time ?? now,
      updatedAt: now,
      userId: userId,
    );

    // 5. 保存记录
    final saved = await _transactionRepo.create(transaction);

    // 6. 更新账户余额
    if (accountId.isNotEmpty) {
      final delta = transaction.type == TransactionType.income
          ? transaction.amount
          : -transaction.amount;
      await _accountRepo.updateBalance(accountId, delta);
    }

    return saved;
  }

  /// 手动记账
  Future<Transaction> manualRecord({
    required double amount,
    required TransactionType type,
    required String categoryId,
    required String accountId,
    String? toAccountId,
    String? merchant,
    String? note,
    List<String> tags = const [],
    DateTime? dateTime,
    required String userId,
  }) async {
    final now = DateTime.now();
    final transaction = Transaction(
      id: _uuid.v4(),
      amount: amount,
      type: type,
      categoryId: categoryId,
      accountId: accountId,
      toAccountId: toAccountId,
      merchant: merchant,
      note: note,
      tags: tags,
      source: TransactionSource.manual,
      status: TransactionStatus.confirmed,
      createdAt: dateTime ?? now,
      updatedAt: now,
      userId: userId,
    );

    final saved = await _transactionRepo.create(transaction);

    // 更新账户余额
    if (type == TransactionType.transfer && toAccountId != null) {
      await _accountRepo.updateBalance(accountId, -amount);
      await _accountRepo.updateBalance(toAccountId, amount);
    } else {
      final delta = type == TransactionType.income ? amount : -amount;
      await _accountRepo.updateBalance(accountId, delta);
    }

    return saved;
  }

  /// 从通知创建待审核记录
  Future<Transaction> createFromNotification({
    required double amount,
    required String merchant,
    required String sourceApp,
    required String userId,
    String? notificationId,
  }) async {
    final now = DateTime.now();

    // 根据来源APP匹配账户
    String accountId = '';
    final accounts = await _accountRepo.getAll();
    final matchedAccount = accounts.where((a) {
      switch (sourceApp) {
        case 'alipay':
          return a.type == AccountType.alipay;
        case 'wechat':
          return a.type == AccountType.wechat;
        default:
          return a.type == AccountType.bank;
      }
    }).firstOrNull;
    if (matchedAccount != null) {
      accountId = matchedAccount.id;
    }

    // 尝试匹配分类
    String categoryId = '';
    final categories = await _categoryRepo.getAll();
    final matchedCategory = categories.where((c) =>
        c.name.contains(merchant) || merchant.contains(c.name)).firstOrNull;
    if (matchedCategory != null) {
      categoryId = matchedCategory.id;
    }

    final transaction = Transaction(
      id: _uuid.v4(),
      amount: amount,
      type: TransactionType.expense,
      categoryId: categoryId,
      accountId: accountId,
      merchant: merchant,
      note: '来自$sourceApp通知',
      source: TransactionSource.notification,
      status: TransactionStatus.pending,
      notificationId: notificationId,
      createdAt: now,
      updatedAt: now,
      userId: userId,
    );

    return await _transactionRepo.create(transaction);
  }

  /// 编辑记录
  Future<Transaction> updateRecord(
    String id, {
    double? amount,
    TransactionType? type,
    String? categoryId,
    String? accountId,
    String? merchant,
    String? note,
    List<String>? tags,
  }) async {
    final existing = await _transactionRepo.getById(id);
    if (existing == null) {
      throw Exception('记录不存在');
    }

    final updated = existing.copyWith(
      amount: amount,
      type: type,
      categoryId: categoryId,
      accountId: accountId,
      merchant: merchant,
      note: note,
      tags: tags,
      updatedAt: DateTime.now(),
    );

    // 如果金额变化，调整余额
    if (amount != null && amount != existing.amount) {
      final oldDelta = existing.type == TransactionType.income
          ? existing.amount
          : -existing.amount;
      final newDelta = updated.type == TransactionType.income
          ? updated.amount
          : -updated.amount;
      final balanceChange = newDelta - oldDelta;
      await _accountRepo.updateBalance(updated.accountId, balanceChange);
    }

    return await _transactionRepo.update(updated);
  }

  /// 删除记录
  Future<void> deleteRecord(String id) async {
    final existing = await _transactionRepo.getById(id);
    if (existing == null) return;

    // 恢复账户余额
    if (existing.status == TransactionStatus.confirmed) {
      final delta = existing.type == TransactionType.income
          ? -existing.amount
          : existing.amount;
      await _accountRepo.updateBalance(existing.accountId, delta);
    }

    await _transactionRepo.delete(id);
  }

  /// 获取NLP解析结果（预览）
  ParseResult previewParse(String input) {
    return _nlpEngine.parse(input);
  }
}
