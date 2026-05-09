# 组件依赖关系

## 依赖矩阵

| 组件 | 依赖的组件 | 被依赖的组件 |
|------|-----------|-------------|
| 记账页面 | RecordingService, BLoC | - |
| 审核页面 | AuditService, BLoC | - |
| 报表页面 | ReportService, BLoC | - |
| 设置页面 | AccountService, AuthService, BLoC | - |
| RecordingService | NlpEngine, AuditEngine, AccountManager, LocalDB | 记账页面, NotificationService |
| AuditService | AuditEngine, AccountManager, LocalDB | 审核页面 |
| ReportService | ReportEngine, LocalDB | 报表页面 |
| AccountService | AccountManager, SyncEngine, LocalDB | 设置页面 |
| SyncService | SyncEngine, CloudService, LocalDB | - |
| AuthService | CloudService (Supabase) | 设置页面 |
| NotificationService | NotificationListener, RecordingService | - |
| NlpEngine | - | RecordingService |
| AuditEngine | - | RecordingService, AuditService |
| ReportEngine | - | ReportService |
| AccountManager | LocalDB | RecordingService, AuditService, AccountService |
| BudgetManager | LocalDB | ReportService |
| LocalDB (Drift) | - | 所有服务层组件 |
| CloudService (Supabase) | - | SyncService, AuthService |
| SyncEngine | LocalDB, CloudService | SyncService, AccountService |
| NotificationListener | - | NotificationService |
| BLoC/Cubit | 所有Service | 所有页面 |

---

## 通信模式

### 1. 表现层 → 业务层 (BLoC模式)

```
Page → BLoC (Event) → BLoC (State) → Page
         ↓
    Service Layer
```

- 页面通过 BLoC Event 触发业务逻辑
- BLoC 调用 Service 层方法
- Service 返回结果后 BLoC 发出新 State
- 页面根据 State 更新UI

### 2. 业务层 → 数据层 (Repository模式)

```
Service → Repository Interface → LocalDB/CloudService
```

- Service 通过 Repository 接口访问数据
- Repository 实现负责本地/云端数据协调
- 隐藏数据源细节

### 3. 通知监听 → 记账 (事件驱动)

```
NotificationListener → Stream → NotificationService → RecordingService
```

- NotificationListener 监听系统通知
- 通过 Stream 发送通知事件
- NotificationService 处理事件并调用 RecordingService

### 4. 同步流程 (异步协调)

```
SyncService → SyncEngine → LocalDB (读变更)
                         → CloudService (推变更)
                         → LocalDB (写更新)
```

---

## 数据流向图

### 快捷记账流程
```
用户输入 → 记账页面 → BLoC → RecordingService → NlpEngine (解析)
                                                → AuditEngine (规则检查)
                                                → LocalDB (保存)
                                                → AccountManager (更新余额)
                                                → BudgetManager (检查预算)
                                                → SyncEngine (触发同步)
```

### 通知自动记账流程
```
系统通知 → NotificationListener → NotificationService → RecordingService
                                                        → AuditEngine (去重检查)
                                                        → LocalDB (创建待审核)
                                                        → 审核页面 (更新UI)
```

### 审核流程
```
用户操作 → 审核页面 → BLoC → AuditService → AuditEngine (检测)
                                           → LocalDB (更新状态)
                                           → AccountManager (更新余额)
                                           → SyncEngine (触发同步)
```

### 数据同步流程
```
定时触发/手动触发 → SyncService → SyncEngine → LocalDB (读取本地变更)
                                             → CloudService (推送到云端)
                                             → CloudService (拉取云端更新)
                                             → LocalDB (写入更新)
                                             → 冲突解决 (最新优先)
```

---

## 模块边界

### 严格边界
- **NlpEngine**: 纯业务逻辑，不依赖任何外部服务
- **AuditEngine**: 纯业务逻辑，不依赖任何外部服务
- **ReportEngine**: 纯业务逻辑，不依赖任何外部服务

### 松散边界
- **LocalDB**: 通过Repository接口抽象，可替换实现
- **CloudService**: 通过接口抽象，可从Supabase切换到Firebase
- **NotificationListener**: 通过接口抽象，可适配不同平台

### 关键依赖
- 所有服务层组件依赖 LocalDB
- SyncService 依赖 LocalDB 和 CloudService
- NotificationService 依赖 NotificationListener 和 RecordingService
