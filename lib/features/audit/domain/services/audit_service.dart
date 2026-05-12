import '../../../core_data/domain/models/transaction.dart';
import '../../../core_data/domain/repositories/transaction_repository.dart';
import '../../../core_data/domain/repositories/account_repository.dart';
import '../engines/audit_engine.dart';

class AuditService {
  final TransactionRepository _transactionRepo;
  final AccountRepository _accountRepo;
  final AuditEngine _auditEngine;
  final List<AuditHistoryEntry> _history = [];

  AuditService(this._transactionRepo, this._accountRepo, this._auditEngine);

  List<AuditHistoryEntry> get history => List.unmodifiable(_history);

  void _recordHistory(String txId, AuditAction action, {String? reason}) {
    _history.add(AuditHistoryEntry(
      transactionId: txId,
      action: action,
      reason: reason,
      timestamp: DateTime.now(),
    ));
  }

  /// 获取待审核记录列表
  Future<List<Transaction>> getPendingRecords() async {
    return await _transactionRepo.getPendingAudit();
  }

  /// 审核单条记录（确认）
  Future<void> approveRecord(
    String id, {
    double? newAmount,
    String? newCategoryId,
    String? newAccountId,
    String? newMerchant,
  }) async {
    final transaction = await _transactionRepo.getById(id);
    if (transaction == null) {
      throw Exception('记录不存在');
    }

    Transaction updated = transaction.copyWith(
      status: TransactionStatus.confirmed,
      updatedAt: DateTime.now(),
    );

    if (newAmount != null) updated = updated.copyWith(amount: newAmount);
    if (newCategoryId != null) updated = updated.copyWith(categoryId: newCategoryId);
    if (newAccountId != null) updated = updated.copyWith(accountId: newAccountId);
    if (newMerchant != null) updated = updated.copyWith(merchant: newMerchant);

    await _transactionRepo.update(updated);

    // 更新账户余额
    final delta = updated.type == TransactionType.income
        ? updated.amount
        : -updated.amount;
    await _accountRepo.updateBalance(updated.accountId, delta);

    _recordHistory(id, AuditAction.approve);
  }

  /// 拒绝单条记录
  Future<void> rejectRecord(String id, {String? reason}) async {
    final transaction = await _transactionRepo.getById(id);
    if (transaction == null) return;

    final updated = transaction.copyWith(
      status: TransactionStatus.rejected,
      auditNote: reason,
      updatedAt: DateTime.now(),
    );

    await _transactionRepo.update(updated);
    _recordHistory(id, AuditAction.reject, reason: reason);
  }

  /// 批量审核（确认）
  Future<void> batchApprove(List<String> ids) async {
    for (final id in ids) {
      await approveRecord(id);
    }
  }

  /// 批量拒绝
  Future<void> batchReject(List<String> ids, {String? reason}) async {
    for (final id in ids) {
      await rejectRecord(id, reason: reason);
    }
  }

  /// 获取重复检测结果
  Future<List<DuplicateGroup>> getDuplicates() async {
    final pending = await _transactionRepo.getPendingAudit();
    final confirmed = await _transactionRepo.getAll(
      status: TransactionStatus.confirmed,
      limit: 100,
    );
    final all = [...pending, ...confirmed];
    return _auditEngine.detectDuplicates(all);
  }

  /// 合并重复记录（保留第一条，删除其他）
  Future<void> mergeDuplicates(List<String> ids) async {
    if (ids.length < 2) return;

    // 保留第一条
    await approveRecord(ids.first);

    // 删除其他
    for (var i = 1; i < ids.length; i++) {
      await rejectRecord(ids[i], reason: '合并到记录 ${ids.first}');
    }
  }

  /// 确认为转账
  Future<void> confirmTransfer(String expenseId, String incomeId) async {
    final expense = await _transactionRepo.getById(expenseId);
    final income = await _transactionRepo.getById(incomeId);

    if (expense == null || income == null) {
      throw Exception('记录不存在');
    }

    // 更新支出记录为转账类型
    final updatedExpense = expense.copyWith(
      type: TransactionType.transfer,
      toAccountId: income.accountId,
      status: TransactionStatus.confirmed,
      auditNote: '确认为转账',
      updatedAt: DateTime.now(),
    );

    // 删除收入记录（合并到转账中）
    final updatedIncome = income.copyWith(
      status: TransactionStatus.rejected,
      auditNote: '合并到转账记录 $expenseId',
      updatedAt: DateTime.now(),
    );

    await _transactionRepo.update(updatedExpense);
    await _transactionRepo.update(updatedIncome);

    // 更新账户余额
    await _accountRepo.updateBalance(expense.accountId, -expense.amount);
    await _accountRepo.updateBalance(income.accountId, income.amount);
  }

  /// 获取缺失记录检测结果
  /// 对比通知自动记录(pending)和已确认记录，找出未审核的通知记录
  Future<List<Transaction>> getMissingRecords() async {
    final confirmed = await _transactionRepo.getAll(
      status: TransactionStatus.confirmed,
      limit: 200,
    );
    final pending = await _transactionRepo.getPendingAudit();

    // 从pending中筛选出通知来源的记录
    final notificationRecords = pending
        .where((t) => t.source == TransactionSource.notification)
        .toList();

    return _auditEngine.detectMissing(
      manual: confirmed,
      fromNotifications: notificationRecords,
    );
  }

  /// 获取异常交易
  Future<List<Transaction>> getAnomalies() async {
    final recent = await _transactionRepo.getAll(
      status: TransactionStatus.confirmed,
      limit: 200,
    );
    return _auditEngine.detectAnomalies(recent);
  }

  /// 补录缺失记录
  Future<void> addMissingRecord(String notificationId) async {
    final transaction = await _transactionRepo.getById(notificationId);
    if (transaction == null) return;

    final updated = transaction.copyWith(
      status: TransactionStatus.confirmed,
      updatedAt: DateTime.now(),
    );

    await _transactionRepo.update(updated);

    // 更新账户余额
    final delta = updated.type == TransactionType.income
        ? updated.amount
        : -updated.amount;
    await _accountRepo.updateBalance(updated.accountId, delta);
  }
}
