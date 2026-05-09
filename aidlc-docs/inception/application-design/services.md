# 服务层设计

## 服务层职责

服务层负责协调多个组件完成业务流程，是表现层和数据层之间的桥梁。

---

## 核心服务

### 1. 记账服务 (RecordingService)

**职责**: 协调NLP引擎、本地数据库、审核引擎完成记账流程

**方法**:

```dart
class RecordingService {
  /// 快捷记账（自然语言输入）
  Future<Transaction> quickRecord(String input);
  
  /// 手动记账
  Future<Transaction> manualRecord(TransactionData data);
  
  /// 语音记账
  Future<Transaction> voiceRecord(String audioPath);
  
  /// 从通知创建待审核记录
  Future<Transaction> createFromNotification(NotificationData data);
  
  /// 编辑记录
  Future<Transaction> updateRecord(String id, TransactionData data);
  
  /// 删除记录
  Future<void> deleteRecord(String id);
}
```

**业务流程 - 快捷记账**:
1. 调用 NlpEngine.parse() 解析输入
2. 调用 NlpEngine.recommendCategory() 获取分类推荐
3. 创建 Transaction 对象
4. 调用 AuditEngine.applyRules() 检查是否自动通过
5. 保存到本地数据库
6. 如果有用户修正，调用 NlpEngine.learnPreference() 学习

**业务流程 - 通知记账**:
1. NotificationListener 收到通知
2. 调用 NotificationListener.parseNotification() 解析
3. 调用 AuditEngine.detectDuplicates() 检查重复
4. 如果非重复，创建待审核记录
5. 保存到本地数据库

---

### 2. 审核服务 (AuditService)

**职责**: 协调审核引擎、本地数据库完成审核流程

**方法**:

```dart
class AuditService {
  /// 获取待审核记录列表
  Future<List<Transaction>> getPendingRecords();
  
  /// 审核单条记录
  Future<void> approveRecord(String id, {TransactionData? modifications});
  
  /// 拒绝单条记录
  Future<void> rejectRecord(String id);
  
  /// 批量审核
  Future<void> batchApprove(List<String> ids);
  
  /// 批量拒绝
  Future<void> batchReject(List<String> ids);
  
  /// 获取重复检测结果
  Future<List<DuplicateGroup>> getDuplicates();
  
  /// 合并重复记录
  Future<void> mergeDuplicates(List<String> ids);
  
  /// 确认为转账
  Future<void> confirmTransfer(String expenseId, String incomeId);
  
  /// 获取缺失记录检测结果
  Future<List<Transaction>> getMissingRecords();
  
  /// 补录缺失记录
  Future<void> addMissingRecord(String notificationId);
}
```

**业务流程 - 审核记录**:
1. 用户查看待审核队列
2. 用户选择记录进行审核
3. 用户可修改分类/金额/账户
4. 调用 approveRecord() 确认
5. 更新记录状态为"已确认"
6. 调用 AccountManager.recalculateBalance() 更新余额
7. 如果余额变化，检查预算状态

---

### 3. 报表服务 (ReportService)

**职责**: 协调报表引擎、本地数据库生成报表数据

**方法**:

```dart
class ReportService {
  /// 获取月度概览
  Future<MonthlyOverview> getMonthlyOverview(String month);
  
  /// 获取收支趋势
  Future<TrendData> getTrend(DateTime start, DateTime end, GroupBy groupBy);
  
  /// 获取分类统计
  Future<List<CategoryStat>> getCategoryStats(DateTime start, DateTime end);
  
  /// 获取预算状态
  Future<BudgetStatus> getBudgetStatus(String month);
  
  /// 获取消费洞察
  Future<List<Insight>> getInsights(String month);
  
  /// 导出数据
  Future<File> exportData(DateTime start, DateTime end, ExportFormat format);
}
```

---

### 4. 账户服务 (AccountService)

**职责**: 协调账户管理器、本地数据库、同步引擎

**方法**:

```dart
class AccountService {
  /// 获取所有账户
  Future<List<Account>> getAccounts();
  
  /// 添加账户
  Future<Account> addAccount(AccountData data);
  
  /// 更新账户
  Future<Account> updateAccount(String id, AccountData data);
  
  /// 删除账户
  Future<void> deleteAccount(String id);
  
  /// 转账
  Future<void> transfer(String fromId, String toId, double amount, String? note);
  
  /// 同步账户余额
  Future<void> syncBalances();
}
```

---

### 5. 同步服务 (SyncService)

**职责**: 协调同步引擎、本地数据库、云端服务

**方法**:

```dart
class SyncService {
  /// 触发完整同步
  Future<SyncResult> sync();
  
  /// 仅推送本地变更
  Future<SyncResult> pushOnly();
  
  /// 仅拉取云端更新
  Future<SyncResult> pullOnly();
  
  /// 获取同步状态
  SyncStatus getStatus();
  
  /// 获取上次同步时间
  DateTime? getLastSyncTime();
}
```

**自动同步触发时机**:
- 应用启动时
- 网络恢复时
- 新记录创建后（延迟5秒）
- 用户手动触发

---

### 6. 认证服务 (AuthService)

**职责**: 协调Supabase认证

**方法**:

```dart
class AuthService {
  /// 匿名使用（本地模式）
  Future<void> useAnonymously();
  
  /// 邮箱注册
  Future<User> signUpWithEmail(String email, String password);
  
  /// 邮箱登录
  Future<User> signInWithEmail(String email, String password);
  
  /// 手机号登录
  Future<User> signInWithPhone(String phone);
  
  /// 第三方登录（微信）
  Future<User> signInWithWechat();
  
  /// 第三方登录（Google）
  Future<User> signInWithGoogle();
  
  /// 登出
  Future<void> signOut();
  
  /// 获取当前用户
  User? getCurrentUser();
  
  /// 检查是否已登录
  bool isLoggedIn();
}
```

---

### 7. 通知服务 (NotificationService)

**职责**: 协调通知监听器、记账服务

**方法**:

```dart
class NotificationService {
  /// 开始监听
  Future<void> startListening();
  
  /// 停止监听
  void stopListening();
  
  /// 设置监听的APP
  void setWatchedApps(List<String> apps);
  
  /// 获取监听的APP列表
  List<String> getWatchedApps();
  
  /// 检查权限
  Future<bool> checkPermission();
  
  /// 请求权限
  Future<bool> requestPermission();
}
```

**通知处理流程**:
1. NotificationListener 收到系统通知
2. 调用 parseNotification() 解析
3. 调用 AuditEngine.detectDuplicates() 检查重复
4. 如果非重复，调用 RecordingService.createFromNotification()
5. 创建待审核记录
