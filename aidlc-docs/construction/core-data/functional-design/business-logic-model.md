# 业务逻辑模型

## 核心业务流程

### 1. 交易记录生命周期

```
创建记录
    │
    ├── 手动输入 ──→ 直接确认 ──→ 更新余额 ──→ 触发同步
    │
    ├── NLP解析 ──→ 显示解析结果 ──→ 用户确认 ──→ 更新余额 ──→ 触发同步
    │                  │
    │                  └──→ 用户修正 ──→ 学习偏好 ──→ 更新余额 ──→ 触发同步
    │
    └── 通知记录 ──→ 去重检查 ──→ 创建待审核 ──→ 审核队列
                         │
                         └──→ 重复则忽略
```

### 2. 审核流程

```
待审核记录
    │
    ├── 单条审核 ──→ 确认 ──→ 更新状态 ──→ 更新余额 ──→ 触发同步
    │                │
    │                └──→ 拒绝 ──→ 更新状态 ──→ 不影响余额
    │
    ├── 批量审核 ──→ 全选确认/拒绝 ──→ 批量更新
    │
    └── 重复处理 ──→ 合并 ──→ 保留一条 ──→ 删除重复
                    │
                    └──→ 保留两条 ──→ 都确认
```

### 3. 同步流程

```
触发同步（启动/网络恢复/手动/延迟触发）
    │
    ├── 检查网络状态
    │     ├── 良好 ──→ 实时同步
    │     └── 不佳 ──→ 加入本地队列
    │
    ├── 推送本地变更
    │     ├── 读取本地变更列表
    │     ├── 上传到 Supabase
    │     └── 标记已同步
    │
    ├── 拉取云端更新
    │     ├── 获取云端变更
    │     ├── 写入本地数据库
    │     └── 处理冲突
    │
    └── 冲突处理
          ├── 检测冲突（同一记录双方都有修改）
          ├── 标记为冲突状态
          └── 等待用户选择
```

### 4. 账户余额计算

```
余额更新触发条件：
    │
    ├── 新增已确认记录 ──→ 按类型调整余额
    │     ├── 收入：balance += amount
    │     ├── 支出：balance -= amount
    │     └── 转账：from.balance -= amount, to.balance += amount
    │
    ├── 修改已确认记录 ──→ 计算差额调整
    │     ├── 金额变化：delta = newAmount - oldAmount
    │     └── 按类型应用差额
    │
    ├── 删除已确认记录 ──→ 反向调整余额
    │
    └── 全量重算 ──→ 遍历所有已确认记录重新计算
```

### 5. 预算监控

```
预算监控触发条件：
    │
    ├── 支出记录确认后 ──→ 检查相关预算
    │     ├── 计算分类已支出金额
    │     ├── 计算使用率 = 已支出 / 预算 * 100%
    │     ├── 使用率 >= 80% ──→ 发送预警通知
    │     └── 使用率 >= 100% ──→ 发送超支通知
    │
    └── 查询预算状态 ──→ 实时计算使用率
```

---

## Repository 接口设计

### TransactionRepository

```dart
abstract class TransactionRepository {
  // CRUD
  Future<Transaction> create(Transaction transaction);
  Future<Transaction> update(Transaction transaction);
  Future<void> delete(String id);
  Future<Transaction?> getById(String id);
  
  // 查询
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
  
  // 统计
  Future<double> getTotalByType(TransactionType type, DateTime start, DateTime end);
  Future<Map<String, double>> getTotalByCategory(DateTime start, DateTime end);
  Future<double> getTotalByAccount(String accountId, DateTime start, DateTime end);
  
  // 审核相关
  Future<List<Transaction>> getPendingAudit();
  Future<List<Transaction>> getDuplicates(String transactionId);
  
  // 同步相关
  Future<List<Transaction>> getUnsynced();
  Future<void> markSynced(List<String> ids);
  Future<void> markConflict(String id, Transaction cloudVersion);
}
```

### AccountRepository

```dart
abstract class AccountRepository {
  Future<Account> create(Account account);
  Future<Account> update(Account account);
  Future<void> delete(String id);
  Future<Account?> getById(String id);
  Future<List<Account>> getAll({bool includeArchived = false});
  Future<void> updateBalance(String accountId, Decimal delta);
  Future<void> recalculateBalance(String accountId);
}
```

### CategoryRepository

```dart
abstract class CategoryRepository {
  Future<Category> create(Category category);
  Future<Category> update(Category category);
  Future<void> delete(String id);
  Future<Category?> getById(String id);
  Future<List<Category>> getAll({TransactionType? type, String? parentId});
  Future<List<Category>> getDefaults();
}
```

### BudgetRepository

```dart
abstract class BudgetRepository {
  Future<Budget> create(Budget budget);
  Future<Budget> update(Budget budget);
  Future<void> delete(String id);
  Future<List<Budget>> getByMonth(String month);
  Future<Budget?> getByMonthAndCategory(String month, String? categoryId);
  Future<double> getSpentAmount(String month, String? categoryId);
}
```

### NlpPreferenceRepository

```dart
abstract class NlpPreferenceRepository {
  Future<void> save(String keyword, String categoryId, {String? accountId});
  Future<NlpPreference?> getByKeyword(String keyword);
  Future<List<NlpPreference>> getTopByKeyword(String keyword, {int limit = 3});
  Future<void> incrementHitCount(String id);
}
```

---

## 服务层编排

### SyncService 编排逻辑

```dart
class SyncServiceImpl implements SyncService {
  final TransactionRepository _transactionRepo;
  final AccountRepository _accountRepo;
  final CategoryRepository _categoryRepo;
  final BudgetRepository _budgetRepo;
  final SupabaseClient _supabase;
  
  Future<SyncResult> sync() async {
    // 1. 检查网络状态
    final isOnline = await _checkNetwork();
    if (!isOnline) return SyncResult.offline();
    
    // 2. 获取本地未同步变更
    final unsynced = await _transactionRepo.getUnsynced();
    
    // 3. 推送本地变更
    for (final transaction in unsynced) {
      try {
        await _supabase.from('transactions').upsert(transaction.toCloud());
        await _transactionRepo.markSynced([transaction.id]);
      } catch (e) {
        // 处理冲突或错误
        if (e is ConflictException) {
          await _transactionRepo.markConflict(transaction.id, e.cloudVersion);
        }
      }
    }
    
    // 4. 拉取云端更新
    final lastSync = await _getLastSyncTime();
    final cloudChanges = await _supabase
        .from('transactions')
        .select()
        .gte('updated_at', lastSync);
    
    // 5. 写入本地（检测冲突）
    for (final cloudTx in cloudChanges) {
      final localTx = await _transactionRepo.getById(cloudTx.id);
      if (localTx != null && localTx.updatedAt > lastSync) {
        // 双方都有修改，标记冲突
        await _transactionRepo.markConflict(localTx.id, cloudTx);
      } else {
        // 直接写入
        await _transactionRepo.create(cloudTx.toLocal());
      }
    }
    
    // 6. 更新同步时间
    await _setLastSyncTime(DateTime.now());
    
    return SyncResult.success(
      pushed: unsynced.length,
      pulled: cloudChanges.length,
    );
  }
}
```
