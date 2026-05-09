# Unit 1: 核心数据层 - 代码生成计划

## 单元上下文

- **单元**: 核心数据层 (Core Data Layer)
- **依赖**: 无（基础单元）
- **包含故事**: US-7.1, US-7.2, US-7.3, US-8.1, US-2.4
- **代码位置**: `/home/yangshuai/code/ledgerly/`

## 执行步骤

- [ ] Step 1: Flutter项目初始化
  - 创建Flutter项目结构
  - 配置pubspec.yaml依赖
  - 配置目录结构（lib/features/core_data/）

- [ ] Step 2: 数据模型层 (Domain Models)
  - 创建 Transaction 模型
  - 创建 Account 模型
  - 创建 Category 模型
  - 创建 Budget 模型
  - 创建 User 模型
  - 创建枚举类型（TransactionType, AccountType等）

- [ ] Step 3: Drift本地数据库
  - 创建 Drift 表定义
  - 创建 AppDatabase 类
  - 配置 SQLCipher 加密

- [ ] Step 4: Repository接口
  - 创建 TransactionRepository 接口
  - 创建 AccountRepository 接口
  - 创建 CategoryRepository 接口
  - 创建 BudgetRepository 接口

- [ ] Step 5: Repository实现
  - 实现 TransactionRepositoryImpl
  - 实现 AccountRepositoryImpl
  - 实现 CategoryRepositoryImpl
  - 实现 BudgetRepositoryImpl

- [ ] Step 6: Supabase集成
  - 配置 Supabase 客户端
  - 创建远程数据源
  - 配置 RLS 策略SQL

- [ ] Step 7: 同步引擎
  - 实现 SyncQueue
  - 实现 NetworkMonitor
  - 实现 SyncEngine
  - 实现 ConflictResolver

- [ ] Step 8: 认证服务
  - 实现 AuthService（匿名/邮箱/第三方登录）
  - 配置 Supabase Auth

- [ ] Step 9: 通知监听框架
  - 创建 NotificationListener 接口
  - 创建 NotificationData 模型

- [ ] Step 10: 依赖注入配置
  - 配置 get_it 服务定位器
  - 注册所有Repository和Service

- [ ] Step 11: 单元测试
  - Repository层测试
  - 数据模型测试
  - 同步引擎测试

- [ ] Step 12: 文档生成
  - 代码结构文档
  - API文档摘要
