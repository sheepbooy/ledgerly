import '../models/transaction.dart';

abstract class TransactionRepository {
  /// 创建交易记录
  Future<Transaction> create(Transaction transaction);

  /// 更新交易记录
  Future<Transaction> update(Transaction transaction);

  /// 删除交易记录
  Future<void> delete(String id);

  /// 根据ID获取交易记录
  Future<Transaction?> getById(String id);

  /// 获取交易记录列表
  Future<List<Transaction>> getAll({
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
    String? accountId,
    TransactionType? type,
    TransactionStatus? status,
    int? limit,
    int? offset,
  });

  /// 按类型统计金额
  Future<double> getTotalByType(
      TransactionType type, DateTime start, DateTime end);

  /// 按分类统计金额
  Future<Map<String, double>> getTotalByCategory(
      DateTime start, DateTime end);

  /// 按账户统计金额
  Future<double> getTotalByAccount(
      String accountId, DateTime start, DateTime end);

  /// 获取待审核记录
  Future<List<Transaction>> getPendingAudit();

  /// 获取未同步记录
  Future<List<Transaction>> getUnsynced();

  /// 标记为已同步
  Future<void> markSynced(List<String> ids);

  /// 标记冲突
  Future<void> markConflict(String id, Transaction cloudVersion);
}
