# Unit 1: 核心数据层 - 逻辑组件

## 逻辑组件清单

### 1. SyncQueue（同步队列）

**职责**: 管理待同步的本地变更

**数据结构**:
```dart
class SyncQueueItem {
  final String id;
  final String tableName;     // 表名
  final String recordId;      // 记录ID
  final SyncOperation operation; // INSERT/UPDATE/DELETE
  final Map<String, dynamic>? data; // 变更数据
  final DateTime createdAt;
  final int retryCount;
  final SyncStatus status;
}

enum SyncOperation { insert, update, delete }
enum SyncStatus { pending, syncing, failed, completed }
```

**行为**:
- 入队：数据变更时添加
- 出队：同步成功后移除
- 重试：失败后增加重试计数
- 清理：超过最大重试次数标记为失败

---

### 2. NetworkMonitor（网络监控器）

**职责**: 检测网络状态变化

**接口**:
```dart
abstract class NetworkMonitor {
  Stream<bool> get onConnectivityChanged;
  Future<bool> get isConnected;
  Future<NetworkQuality> get quality;
}

enum NetworkQuality { good, poor, offline }
```

**行为**:
- 监听网络状态变化
- 评估网络质量（延迟测试）
- 通知同步引擎调整策略

---

### 3. ConflictResolver（冲突解决器）

**职责**: 检测和标记数据冲突

**接口**:
```dart
abstract class ConflictResolver {
  /// 检测冲突
  Future<List<Conflict>> detectConflicts(List<CloudRecord> cloudChanges);
  
  /// 标记冲突
  Future<void> markConflict(String recordId, Transaction local, Transaction cloud);
  
  /// 解决冲突
  Future<void> resolve(String recordId, ConflictResolution resolution);
  
  /// 获取所有冲突
  Future<List<Conflict>> getAllConflicts();
}

enum ConflictResolution { useLocal, useCloud, merge }
```

---

### 4. CacheManager（缓存管理器）

**职责**: 管理内存缓存

**接口**:
```dart
abstract class CacheManager {
  /// 获取缓存
  T? get<T>(String key);
  
  /// 设置缓存
  void set<T>(String key, T value, {Duration? ttl});
  
  /// 清除缓存
  void invalidate(String key);
  
  /// 清除所有缓存
  void clearAll();
  
  /// 清除特定表的缓存
  void invalidateTable(String tableName);
}
```

**缓存策略**:
| 数据类型 | 缓存位置 | TTL | 失效时机 |
|---------|---------|-----|---------|
| 分类列表 | 内存 | 永久 | 分类变更时 |
| 账户列表 | 内存 | 永久 | 账户变更时 |
| 用户信息 | 内存 | 1小时 | 用户信息变更时 |
| 交易记录 | 不缓存 | - | - |

---

### 5. EncryptionManager（加密管理器）

**职责**: 管理数据库加密密钥

**接口**:
```dart
abstract class EncryptionManager {
  /// 获取或生成加密密钥
  Future<String> getOrCreateKey();
  
  /// 存储密钥到安全存储
  Future<void> storeKey(String key);
  
  /// 验证密钥是否有效
  Future<bool> validateKey(String key);
}
```

**实现要点**:
- 使用 Flutter Secure Storage 存储密钥
- 首次启动时生成随机密钥
- 密钥长度256位

---

### 6. InputValidator（输入验证器）

**职责**: 验证所有用户输入

**接口**:
```dart
abstract class InputValidator {
  /// 验证金额
  ValidationResult validateAmount(dynamic value);
  
  /// 验证日期
  ValidationResult validateDate(dynamic value);
  
  /// 验证UUID
  ValidationResult validateId(dynamic value);
  
  /// 验证文本（防XSS）
  ValidationResult validateText(String value, {int? maxLength});
  
  /// 清理文本
  String sanitizeText(String value);
}

class ValidationResult {
  final bool isValid;
  final String? errorMessage;
}
```

---

### 7. PbtTestHarness（PBT测试工具）

**职责**: 提供PBT测试基础设施

**接口**:
```dart
abstract class PbtTestHarness {
  /// 生成随机Transaction
  Transaction genTransaction();
  
  /// 生成随机Account
  Account genAccount();
  
  /// 生成随机Category
  Category genCategory();
  
  /// 生成随机正数金额
  Decimal genPositiveAmount();
  
  /// 生成随机日期范围
  DateRange genDateRange();
}
```

---

## 组件依赖关系

```
┌─────────────────────────────────────────────────┐
│                  Repository Layer                │
│  ┌──────────────┐  ┌──────────────┐             │
│  │ Transaction  │  │   Account    │  ...         │
│  │ Repository   │  │  Repository  │             │
│  └──────┬───────┘  └──────┬───────┘             │
│         │                 │                      │
│  ┌──────▼─────────────────▼──────┐              │
│  │        CacheManager           │              │
│  └──────────────┬────────────────┘              │
│                 │                                │
│  ┌──────────────▼────────────────┐              │
│  │         Drift DB              │              │
│  │    (SQLCipher加密)            │              │
│  └──────────────┬────────────────┘              │
│                 │                                │
│  ┌──────────────▼────────────────┐              │
│  │     EncryptionManager         │              │
│  │   (Flutter Secure Storage)    │              │
│  └───────────────────────────────┘              │
└─────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────┐
│                  Sync Layer                      │
│  ┌──────────────┐  ┌──────────────┐             │
│  │  SyncQueue   │  │NetworkMonitor│             │
│  └──────┬───────┘  └──────┬───────┘             │
│         │                 │                      │
│  ┌──────▼─────────────────▼──────┐              │
│  │      ConflictResolver         │              │
│  └──────────────┬────────────────┘              │
│                 │                                │
│  ┌──────────────▼────────────────┐              │
│  │      SyncEngine               │              │
│  │   (Supabase Client)           │              │
│  └───────────────────────────────┘              │
└─────────────────────────────────────────────────┘
```
