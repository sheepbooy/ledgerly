# 单元依赖矩阵

## 依赖关系图

```
Unit 1: 核心数据层 (Foundation)
    ↑       ↑       ↑       ↑
    |       |       |       |
Unit 2  Unit 3  Unit 4  Unit 5
智能记账 审核机制 报表统计 账户预算
    ↑
    |
  Unit 3（审核依赖记账的通知服务）
```

## 依赖矩阵

| 单元 | 依赖的单元 | 被依赖的单元 |
|------|-----------|-------------|
| Unit 1: 核心数据层 | 无 | Unit 2, Unit 3, Unit 4, Unit 5 |
| Unit 2: 智能记账 | Unit 1 | Unit 3 |
| Unit 3: 审核机制 | Unit 1, Unit 2 | 无 |
| Unit 4: 报表统计 | Unit 1 | 无 |
| Unit 5: 账户预算 | Unit 1 | 无 |

## 依赖详情

### Unit 2 → Unit 1
- RecordingService 需要 LocalDB 保存记录
- RecordingService 需要 Repository 接口访问数据
- NotificationService 需要 NotificationListener 框架

### Unit 3 → Unit 1
- AuditService 需要 LocalDB 查询和更新记录
- AuditEngine 需要 Repository 接口访问数据

### Unit 3 → Unit 2
- AuditService 需要 NotificationService 获取通知记录
- 审核页面需要 RecordingService 更新记录

### Unit 4 → Unit 1
- ReportService 需要 LocalDB 查询统计数据
- ReportEngine 需要 Repository 接口访问数据

### Unit 5 → Unit 1
- AccountService 需要 LocalDB 管理账户数据
- AccountManager 需要 Repository 接口访问数据

## 接口契约

### Unit 1 提供给其他单元的接口

```dart
// Repository 接口
abstract class TransactionRepository {
  Future<List<Transaction>> getAll();
  Future<Transaction> getById(String id);
  Future<Transaction> create(Transaction transaction);
  Future<Transaction> update(Transaction transaction);
  Future<void> delete(String id);
  Future<List<Transaction>> getByDateRange(DateTime start, DateTime end);
  Future<List<Transaction>> getByCategory(String categoryId);
  Future<List<Transaction>> getPendingAudit();
}

abstract class AccountRepository {
  Future<List<Account>> getAll();
  Future<Account> getById(String id);
  Future<Account> create(Account account);
  Future<Account> update(Account account);
  Future<void> delete(String id);
}

abstract class CategoryRepository {
  Future<List<Category>> getAll();
  Future<Category> getById(String id);
}

abstract class BudgetRepository {
  Future<List<Budget>> getByMonth(String month);
  Future<Budget> create(Budget budget);
  Future<Budget> update(Budget budget);
}

// 同步接口
abstract class SyncService {
  Future<SyncResult> sync();
  Future<SyncResult> pushChanges();
  Future<SyncResult> pullChanges();
}

// 认证接口
abstract class AuthService {
  Future<User?> getCurrentUser();
  Future<User> signInAnonymously();
  Future<User> signInWithEmail(String email, String password);
  Future<void> signOut();
}

// 通知监听接口
abstract class NotificationListenerService {
  Future<void> startListening();
  void stopListening();
  Stream<NotificationData> get notificationStream;
  Future<bool> hasPermission();
  Future<bool> requestPermission();
}
```
