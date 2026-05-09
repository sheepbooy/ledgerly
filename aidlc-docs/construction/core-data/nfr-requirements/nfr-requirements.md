# Unit 1: 核心数据层 - NFR需求

## 性能需求

| 需求ID | 需求描述 | 目标值 |
|--------|---------|--------|
| NFR-PERF-01 | 数据库查询响应时间 | < 100ms（单表查询） |
| NFR-PERF-02 | 批量数据写入性能 | 100条记录 < 500ms |
| NFR-PERF-03 | 同步引擎推送延迟 | 网络良好时 < 2s |
| NFR-PERF-04 | 同步引擎拉取延迟 | 增量同步 < 3s |
| NFR-PERF-05 | 应用启动数据库初始化 | < 500ms |

## 可靠性需求

| 需求ID | 需求描述 | 目标值 |
|--------|---------|--------|
| NFR-REL-01 | 数据持久性 | 本地数据不丢失（应用崩溃后可恢复） |
| NFR-REL-02 | 同步可靠性 | 同步失败时保留本地队列，支持重试 |
| NFR-REL-03 | 冲突处理 | 冲突数据不丢失，等待用户选择 |
| NFR-REL-04 | 事务完整性 | 相关操作（如转账）在同一事务中完成 |

## 安全需求（安全基线扩展）

| 需求ID | 安全规则 | 需求描述 |
|--------|---------|---------|
| NFR-SEC-01 | SECURITY-01 | 本地数据库加密存储（SQLCipher/Drift加密） |
| NFR-SEC-02 | SECURITY-01 | 云端数据传输使用TLS 1.2+ |
| NFR-SEC-03 | SECURITY-03 | 结构化日志，不记录敏感数据 |
| NFR-SEC-04 | SECURITY-05 | 输入验证（金额、日期、ID格式） |
| NFR-SEC-05 | SECURITY-08 | 用户只能访问自己的数据（行级安全） |
| NFR-SEC-06 | SECURITY-09 | 不暴露数据库细节到错误信息 |
| NFR-SEC-07 | SECURITY-12 | 密码使用bcrypt哈希存储 |
| NFR-SEC-08 | SECURITY-12 | Supabase RLS（行级安全策略） |
| NFR-SEC-09 | SECURITY-15 | 数据库操作异常统一处理 |

## 可测试性需求（PBT扩展）

| 需求ID | PBT规则 | 需求描述 |
|--------|---------|---------|
| NFR-PBT-01 | PBT-01 | 识别Repository层可测试属性 |
| NFR-PBT-02 | PBT-02 | 数据序列化/反序列化往返测试 |
| NFR-PBT-03 | PBT-03 | 业务规则不变量测试（余额计算、预算检查） |
| NFR-PBT-04 | PBT-07 | 自定义生成器（Transaction, Account等） |
| NFR-PBT-05 | PBT-09 | 选择Dart PBT框架（fast_check） |

## 可维护性需求

| 需求ID | 需求描述 |
|--------|---------|
| NFR-MAIN-01 | Repository接口抽象，可替换实现 |
| NFR-MAIN-02 | 数据模型与业务逻辑分离 |
| NFR-MAIN-03 | 数据库迁移支持（Drift migration） |
| NFR-MAIN-04 | 单元测试覆盖Repository层 |

## 可用性需求

| 需求ID | 需求描述 |
|--------|---------|
| NFR-USE-01 | 离线时所有本地操作正常工作 |
| NFR-USE-02 | 同步状态在UI中可见 |
| NFR-USE-03 | 冲突记录在UI中高亮提示 |
