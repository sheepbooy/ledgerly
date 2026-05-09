# 组件方法签名

> 注：详细业务规则将在构建阶段的功能设计中定义

---

## NLP解析引擎

```dart
class NlpEngine {
  /// 解析自然语言输入，返回解析结果
  ParseResult parse(String input);
  
  /// 识别文本中的金额
  double? extractAmount(String text);
  
  /// 识别文本中的分类
  String? extractCategory(String text);
  
  /// 识别文本中的账户
  String? extractAccount(String text);
  
  /// 识别文本中的时间
  DateTime? extractTime(String text);
  
  /// 根据历史记录推荐分类
  List<String> recommendCategory(String description);
  
  /// 学记用户修正偏好
  void learnPreference(String keyword, String category);
}

class ParseResult {
  final double? amount;
  final String? category;
  final String? account;
  final DateTime? time;
  final TransactionType type; // income/expense
  final double confidence; // 解析置信度 0-1
}
```

---

## 审核引擎

```dart
class AuditEngine {
  /// 检测重复记录
  List<DuplicateGroup> detectDuplicates(List<Transaction> transactions);
  
  /// 检测缺失记录
  List<Transaction> detectMissing(
    List<Transaction> manual,
    List<Transaction> fromNotifications,
  );
  
  /// 识别转账
  List<TransferPair> detectTransfers(List<Transaction> transactions);
  
  /// 标记异常交易
  List<Transaction> detectAnomalies(List<Transaction> transactions);
  
  /// 应用审核规则
  AuditResult applyRules(Transaction transaction);
  
  /// 批量审核
  void batchApprove(List<String> transactionIds);
  void batchReject(List<String> transactionIds);
}

class DuplicateGroup {
  final List<Transaction> transactions;
  final DuplicateType type; // exact/similar
}

class TransferPair {
  final Transaction expense;
  final Transaction income;
  final double confidence;
}
```

---

## 报表引擎

```dart
class ReportEngine {
  /// 获取收支趋势数据
  TrendData getTrend(DateTime start, DateTime end, GroupBy groupBy);
  
  /// 获取分类统计
  List<CategoryStat> getCategoryStats(DateTime start, DateTime end);
  
  /// 获取预算使用情况
  BudgetStatus getBudgetStatus(String month);
  
  /// 生成消费洞察
  List<Insight> generateInsights(String month);
  
  /// 导出数据
  Future<File> exportToCsv(DateTime start, DateTime end);
}

class TrendData {
  final List<DayData> days;
  final double totalIncome;
  final double totalExpense;
  final double balance;
}
```

---

## 账户管理器

```dart
class AccountManager {
  /// 添加账户
  Future<Account> addAccount(Account account);
  
  /// 更新账户
  Future<Account> updateAccount(Account account);
  
  /// 删除账户
  Future<void> deleteAccount(String accountId);
  
  /// 获取所有账户
  List<Account> getAllAccounts();
  
  /// 获取账户余额
  double getBalance(String accountId);
  
  /// 更新余额（根据交易记录）
  void recalculateBalance(String accountId);
  
  /// 处理转账
  Future<void> transfer(String fromId, String toId, double amount);
}
```

---

## 预算管理器

```dart
class BudgetManager {
  /// 设置月度预算
  Future<void> setMonthlyBudget(String month, double amount);
  
  /// 设置分类预算
  Future<void> setCategoryBudget(String month, String category, double amount);
  
  /// 获取预算状态
  BudgetStatus getStatus(String month);
  
  /// 检查是否超支
  OverspendCheck checkOverspend(String month, String category);
  
  /// 获取超支提醒
  List<OverspendAlert> getAlerts(String month);
}
```

---

## 同步引擎

```dart
class SyncEngine {
  /// 同步所有本地变更到云端
  Future<SyncResult> pushChanges();
  
  /// 拉取云端更新到本地
  Future<SyncResult> pullChanges();
  
  /// 完整双向同步
  Future<SyncResult> fullSync();
  
  /// 解决冲突
  ConflictResolution resolveConflict(Conflict conflict);
  
  /// 检查同步状态
  SyncStatus getStatus();
}
```

---

## 通知监听器

```dart
class NotificationListener {
  /// 开始监听通知
  Future<void> startListening();
  
  /// 停止监听
  void stopListening();
  
  /// 解析通知文本
  NotificationData? parseNotification(String appName, String text);
  
  /// 设置监听的APP列表
  void setWatchedApps(List<String> appNames);
  
  /// 检查权限
  Future<bool> hasPermission();
  
  /// 请求权限
  Future<bool> requestPermission();
}

class NotificationData {
  final String source; // 支付宝/微信/银行
  final double amount;
  final String merchant;
  final TransactionType type;
  final DateTime time;
}
```
