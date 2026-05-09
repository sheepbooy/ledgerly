# 单元定义

## 单元概览

本项目划分为 **5 个功能模块单元**，按基础先行顺序开发：

```
开发顺序:
Unit 1: 核心数据层 (Foundation)
    ↓
Unit 2: 智能记账 (Recording)
    ↓
Unit 3: 审核机制 (Audit)
    ↓
Unit 4: 报表统计 (Reports)
    ↓
Unit 5: 账户预算 (Accounts & Budget)
```

---

## Unit 1: 核心数据层 (Core Data Layer)

### 职责
- 本地数据库初始化和管理（Drift）
- 数据模型定义（所有表结构）
- Supabase 云端服务集成
- 同步引擎（本地↔云端）
- 通知监听器基础框架
- 认证服务

### 包含组件
| 组件 | 类型 | 说明 |
|------|------|------|
| LocalDB (Drift) | 数据层 | 本地数据库，所有表定义 |
| CloudService (Supabase) | 数据层 | 云端存储和认证 |
| SyncEngine | 数据层 | 数据同步和冲突解决 |
| NotificationListener | 数据层 | 系统通知监听框架 |
| AuthService | 服务层 | 用户认证 |

### 数据模型
- Transaction（账目记录）
- Account（账户）
- Category（分类）
- Budget（预算）
- AuditQueue（审核队列）
- NlpPreference（NLP偏好）
- User（用户）

### 交付物
- Drift 数据库定义（表、索引、迁移）
- Supabase 客户端配置
- Repository 接口定义
- 认证流程（匿名/邮箱/第三方）
- 同步引擎框架
- 通知监听器接口

---

## Unit 2: 智能记账 (Smart Recording)

### 职责
- 自然语言解析引擎
- 快捷记账界面
- 手动记账界面
- 记录列表和详情
- 通知自动记账

### 包含组件
| 组件 | 类型 | 说明 |
|------|------|------|
| NlpEngine | 业务层 | 自然语言解析、分类推荐 |
| RecordingService | 服务层 | 记账流程协调 |
| NotificationService | 服务层 | 通知处理协调 |
| 快捷记账页面 | 表现层 | 一句话输入界面 |
| 手动记账页面 | 表现层 | 传统表单界面 |
| 记录列表页面 | 表现层 | 记录浏览界面 |
| 记录详情页面 | 表现层 | 记录查看/编辑 |

### 依赖
- Unit 1（数据层）

### 交付物
- NLP 规则引擎（正则+关键词匹配）
- 分类推荐算法
- 用户偏好学习
- 快捷记账 UI（悬浮按钮+输入框）
- 手动记账 UI（表单）
- 记录列表 UI（按时间/分类）
- 通知解析和处理

---

## Unit 3: 审核机制 (Audit Mechanism)

### 职责
- 重复记录检测
- 缺失记录检测
- 转账识别
- 待审核队列管理
- 批量审核操作
- 自定义审核规则

### 包含组件
| 组件 | 类型 | 说明 |
|------|------|------|
| AuditEngine | 业务层 | 重复检测、缺失检测、转账识别 |
| AuditService | 服务层 | 审核流程协调 |
| 审核队列页面 | 表现层 | 待审核列表 |
| 审核详情页面 | 表现层 | 单条审核/修改 |
| 重复检测页面 | 表现层 | 重复记录对比 |

### 依赖
- Unit 1（数据层）
- Unit 2（智能记账 - NotificationService）

### 交付物
- 重复检测算法（金额+时间+商户）
- 转账识别算法（A支出+B收入）
- 缺失检测逻辑
- 审核队列 UI
- 批量操作 UI
- 重复记录对比 UI

---

## Unit 4: 报表统计 (Reports & Statistics)

### 职责
- 收支趋势图表
- 分类占比统计
- 消费洞察
- 数据导出

### 包含组件
| 组件 | 类型 | 说明 |
|------|------|------|
| ReportEngine | 业务层 | 数据聚合、统计计算 |
| ReportService | 服务层 | 报表生成协调 |
| 统计概览页面 | 表现层 | 月度收支概览 |
| 趋势图表页面 | 表现层 | 收支趋势折线图 |
| 分类统计页面 | 表现层 | 分类占比饼图 |
| 消费洞察页面 | 表现层 | 智能分析和建议 |

### 依赖
- Unit 1（数据层）

### 交付物
- 数据聚合算法
- 图表数据格式
- 消费洞察逻辑
- 统计图表 UI（折线图、饼图）
- 数据导出功能（CSV）

---

## Unit 5: 账户预算 (Accounts & Budget)

### 职责
- 多账户管理
- 账户间转账
- 余额自动计算
- 预算设置和管理
- 超支提醒

### 包含组件
| 组件 | 类型 | 说明 |
|------|------|------|
| AccountManager | 业务层 | 账户CRUD、余额计算 |
| BudgetManager | 业务层 | 预算管理、超支检测 |
| AccountService | 服务层 | 账户服务协调 |
| 账户管理页面 | 表现层 | 账户列表和操作 |
| 预算设置页面 | 表现层 | 预算配置界面 |
| 预算进度页面 | 表现层 | 预算使用展示 |

### 依赖
- Unit 1（数据层）

### 交付物
- 账户 CRUD 逻辑
- 余额自动计算
- 转账处理逻辑
- 预算设置和管理
- 超支检测和提醒
- 账户管理 UI
- 预算设置 UI
- 预算进度 UI

---

## 代码组织结构

```
lib/
├── core/                          # 公共基础
│   ├── constants/                 # 常量定义
│   ├── errors/                    # 错误处理
│   ├── extensions/                # Dart扩展
│   ├── theme/                     # 主题配置
│   ├── utils/                     # 工具函数
│   └── di/                        # 依赖注入
│
├── features/                      # 功能模块（顶层按功能）
│   ├── core_data/                 # Unit 1: 核心数据层
│   │   ├── data/                  # 数据层（内部按层级）
│   │   │   ├── local/             # Drift数据库
│   │   │   ├── remote/            # Supabase
│   │   │   └── repositories/      # Repository实现
│   │   ├── domain/                # 领域层
│   │   │   ├── models/            # 数据模型
│   │   │   └── repositories/      # Repository接口
│   │   └── presentation/          # 表现层（认证相关页面）
│   │
│   ├── recording/                 # Unit 2: 智能记账
│   │   ├── data/
│   │   │   └── nlp/               # NLP规则引擎
│   │   ├── domain/
│   │   │   ├── models/
│   │   │   └── services/          # RecordingService
│   │   └── presentation/
│   │       ├── bloc/              # BLoC状态管理
│   │       ├── pages/             # 页面
│   │       └── widgets/           # 组件
│   │
│   ├── audit/                     # Unit 3: 审核机制
│   │   ├── data/
│   │   ├── domain/
│   │   │   ├── engines/           # AuditEngine
│   │   │   └── services/          # AuditService
│   │   └── presentation/
│   │
│   ├── reports/                   # Unit 4: 报表统计
│   │   ├── data/
│   │   ├── domain/
│   │   │   ├── engines/           # ReportEngine
│   │   │   └── services/          # ReportService
│   │   └── presentation/
│   │
│   └── accounts_budget/           # Unit 5: 账户预算
│       ├── data/
│       ├── domain/
│       │   ├── managers/          # AccountManager, BudgetManager
│       │   └── services/
│       └── presentation/
│
├── app/                           # 应用入口
│   ├── app.dart                   # MaterialApp配置
│   ├── routes.dart                # 路由配置
│   └── observers.dart             # BLoC观察者
│
└── main.dart                      # 入口文件
```
