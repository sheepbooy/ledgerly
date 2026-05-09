# Unit 1: 核心数据层 - NFR设计模式

## 弹性模式

### 1. 重试模式 (Retry Pattern)

**应用场景**: 同步引擎与Supabase通信

```
同步操作
    │
    ├── 成功 ──→ 标记已同步
    │
    └── 失败 ──→ 检查错误类型
                  │
                  ├── 网络错误 ──→ 加入重试队列
                  │                  │
                  │                  ├── 重试1（延迟1s）
                  │                  ├── 重试2（延迟3s）
                  │                  └── 重试3（延迟10s）──→ 标记失败，保留本地
                  │
                  ├── 冲突错误 ──→ 标记冲突，等待用户
                  │
                  └── 服务器错误 ──→ 记录日志，稍后重试
```

**实现要点**:
- 指数退避策略（1s → 3s → 10s）
- 最大重试3次
- 区分可重试错误和不可重试错误
- 重试队列持久化到本地

### 2. 离线队列模式 (Offline Queue Pattern)

**应用场景**: 网络不可用时缓存本地变更

```
数据变更操作
    │
    ├── 网络可用 ──→ 直接同步
    │
    └── 网络不可用 ──→ 写入本地数据库
                      ──→ 加入同步队列表
                      ──→ 标记为待同步
                      
网络恢复时
    │
    └── 读取同步队列 ──→ 按时间顺序批量上传
```

**同步队列表结构**:
```sql
CREATE TABLE sync_queue (
  id UUID PRIMARY KEY,
  table_name TEXT NOT NULL,
  record_id UUID NOT NULL,
  operation TEXT NOT NULL, -- INSERT/UPDATE/DELETE
  data JSONB,
  created_at TIMESTAMPTZ DEFAULT now(),
  retry_count INT DEFAULT 0,
  status TEXT DEFAULT 'pending'
);
```

### 3. 冲突解决模式 (Conflict Resolution Pattern)

**应用场景**: 同一记录本地和云端都有修改

```
拉取云端更新
    │
    ├── 本地无此记录 ──→ 直接写入
    │
    └── 本地有此记录 ──→ 比较 updated_at
                          │
                          ├── 本地更新时间 > 云端 ──→ 保留本地
                          │
                          ├── 云端更新时间 > 本地 ──→ 更新本地
                          │
                          └── 双方都在同步后修改 ──→ 标记冲突
                                                     ──→ 保存两个版本
                                                     ──→ UI高亮提示
                                                     ──→ 等待用户选择
```

---

## 性能模式

### 4. 本地缓存模式 (Local Cache Pattern)

**应用场景**: 频繁读取的数据（分类、账户列表）

```
读取请求
    │
    ├── 缓存命中 ──→ 返回缓存数据
    │
    └── 缓存未命中 ──→ 查询数据库
                      ──→ 写入缓存
                      ──→ 返回数据
                      
数据变更时
    │
    └── 清除相关缓存 ──→ 下次读取时重新加载
```

**缓存策略**:
- 分类列表：内存缓存，变更时清除
- 账户列表：内存缓存，变更时清除
- 交易记录：不缓存（数据量大，查询条件多）

### 5. 懒加载模式 (Lazy Loading Pattern)

**应用场景**: 交易记录列表

```
列表加载
    │
    ├── 首次加载 ──→ 查询最近20条
    │
    └── 滚动到底部 ──→ 加载下20条（分页）
                      
查询优化
    │
    └── 使用 offset + limit 分页
    └── 按 created_at 倒序
    └── 建立索引：(user_id, created_at DESC)
```

---

## 安全模式

### 6. 数据加密模式 (Data Encryption Pattern)

**应用场景**: 本地数据库存储

```
写入数据
    │
    └── Drift ORM ──→ SQLCipher ──→ 加密存储
                      
读取数据
    │
    └── SQLCipher ──→ 解密 ──→ Drift ORM ──→ 返回明文
```

**加密配置**:
- 使用SQLCipher加密整个数据库
- 加密密钥存储在Flutter Secure Storage
- 应用启动时从Secure Storage读取密钥

### 7. 行级安全模式 (Row Level Security Pattern)

**应用场景**: Supabase云端数据访问

```
Supabase查询
    │
    └── PostgreSQL RLS ──→ 检查 auth.uid() = user_id
                          │
                          ├── 匹配 ──→ 返回数据
                          │
                          └── 不匹配 ──→ 返回空/拒绝
```

**RLS策略**:
- 所有表启用RLS
- 策略：`auth.uid() = user_id`
- 分类表特殊处理：系统预设分类(user_id IS NULL)所有人可见

### 8. 输入验证模式 (Input Validation Pattern)

**应用场景**: 所有用户输入

```
用户输入
    │
    └── BLoC层验证
          │
          ├── 金额：> 0，最多2位小数
          ├── 日期：有效日期格式
          ├── ID：UUID格式
          ├── 文本：长度限制，XSS过滤
          └── 验证失败 ──→ 返回错误信息
```

---

## PBT测试模式

### 9. Repository往返测试 (Repository Round-trip Test)

**应用场景**: 数据序列化/反序列化

```dart
// PBT属性：创建 -> 读取 -> 相等
property('transaction round-trip', () async {
  final tx = genTransaction(); // 生成随机Transaction
  final created = await repo.create(tx);
  final loaded = await repo.getById(created.id);
  expect(loaded, equals(created));
});
```

### 10. 业务规则不变量测试 (Business Rule Invariant Test)

**应用场景**: 余额计算、预算检查

```dart
// PBT属性：收入增加余额，支出减少余额
property('balance invariant', () async {
  final account = genAccount();
  final amount = genPositiveDecimal();
  
  final initialBalance = account.balance;
  await recordIncome(account.id, amount);
  
  final newBalance = await getBalance(account.id);
  expect(newBalance, equals(initialBalance + amount));
});
```
