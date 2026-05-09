# 应用设计汇总

## 技术栈

| 层级 | 技术选择 | 说明 |
|------|---------|------|
| 架构模式 | BLoC + Repository | Flutter主流模式，可测试性好 |
| 状态管理 | BLoC/Cubit | 事件驱动，状态可预测 |
| 本地数据库 | Drift (SQLite ORM) | 类型安全，支持复杂查询 |
| 云端服务 | Supabase | 开源，基于PostgreSQL，实时同步 |
| NLP引擎 | 纯规则引擎 | 正则+关键词匹配，简单可靠 |

---

## 架构分层

```
┌─────────────────────────────────────┐
│         Presentation Layer          │
│    (Pages + BLoC/Cubit)             │
├─────────────────────────────────────┤
│         Business Layer              │
│    (Services + Engines)             │
├─────────────────────────────────────┤
│         Data Layer                  │
│    (LocalDB + CloudService)         │
└─────────────────────────────────────┘
```

---

## 核心组件

### 业务引擎（纯逻辑，无外部依赖）
1. **NlpEngine** - 自然语言解析、分类推荐、偏好学习
2. **AuditEngine** - 重复检测、缺失检测、转账识别、规则应用
3. **ReportEngine** - 数据聚合、统计计算、洞察生成
4. **AccountManager** - 账户CRUD、余额计算、转账处理
5. **BudgetManager** - 预算管理、超支检测

### 服务层（协调组件）
1. **RecordingService** - 协调记账流程
2. **AuditService** - 协调审核流程
3. **ReportService** - 协调报表生成
4. **AccountService** - 协调账户管理
5. **SyncService** - 协调数据同步
6. **AuthService** - 协调用户认证
7. **NotificationService** - 协调通知监听

### 数据层
1. **LocalDB (Drift)** - 本地数据持久化
2. **CloudService (Supabase)** - 云端存储和认证
3. **SyncEngine** - 本地与云端同步
4. **NotificationListener** - 系统通知监听

---

## 数据流

### 快捷记账
```
用户输入 → NlpEngine.parse() → AuditEngine.applyRules() → LocalDB.save()
```

### 通知自动记账
```
系统通知 → NotificationListener → AuditEngine.detectDuplicates() → LocalDB.createPending()
```

### 审核确认
```
用户确认 → AuditService.approve() → AccountManager.recalculateBalance() → SyncEngine.sync()
```

---

## 关键设计决策

1. **BLoC + Repository**: 表现层与业务层解耦，便于测试
2. **纯规则NLP**: 简单可靠，无需ML模型，离线可用
3. **Drift ORM**: 类型安全，编译时检查SQL，避免运行时错误
4. **Supabase**: 开源替代Firebase，基于PostgreSQL，无供应商锁定
5. **本地优先**: 所有操作先写本地，异步同步到云端
