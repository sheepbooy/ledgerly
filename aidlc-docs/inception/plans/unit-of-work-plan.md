# 单元生成计划

## 系统分析

本项目是一个 Flutter 单体移动应用，不是微服务。因此"单元"是指应用内的逻辑模块划分，用于组织代码和开发任务。

---

## 执行清单

- [ ] Step 1: 确定单元划分策略
- [ ] Step 2: 生成 unit-of-work.md（单元定义）
- [ ] Step 3: 生成 unit-of-work-dependency.md（依赖矩阵）
- [ ] Step 4: 生成 unit-of-work-story-map.md（故事映射）
- [ ] Step 5: 验证单元边界和完整性

---

## 问题

### 问题 1: 单元划分粒度

您希望按什么粒度划分开发单元？

A) 按功能模块（5个单元：核心数据层、智能记账、审核机制、报表统计、账户预算）
B) 按技术层级（3个单元：数据层、业务层、表现层）
C) 按Epic对应（8个单元：每个Epic一个单元）
D) 精简版（3个单元：基础功能、智能功能、报表设置）
E) 其他（请在 [Answer]: 标签后描述）

[Answer]:A

---

### 问题 2: 开发顺序

您希望按什么顺序开发这些单元？

A) 基础先行 - 先核心数据层，再业务功能
B) 用户价值优先 - 先智能记账（核心卖点），再其他
C) 并行开发 - 所有单元同时推进
D) 由您决定顺序
E) 其他（请在 [Answer]: 标签后描述）

[Answer]:A

---

### 问题 3: 代码组织

Flutter项目代码如何组织？

A) 按功能模块分目录（lib/features/recording/、lib/features/audit/）
B) 按技术层级分目录（lib/data/、lib/domain/、lib/presentation/）
C) 混合方式 - 顶层按功能，内部按层级
D) 参考官方推荐结构
E) 其他（请在 [Answer]: 标签后描述）

[Answer]:C

---

## 生成产物

### 必须产物
1. `aidlc-docs/inception/application-design/unit-of-work.md` - 单元定义和职责
2. `aidlc-docs/inception/application-design/unit-of-work-dependency.md` - 依赖矩阵
3. `aidlc-docs/inception/application-design/unit-of-work-story-map.md` - 故事到单元的映射
