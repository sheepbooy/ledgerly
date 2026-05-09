# Unit 1: 核心数据层 - 功能设计计划

## 执行清单

- [ ] Step 1: 设计数据模型（Domain Entities）
- [ ] Step 2: 定义业务规则（Business Rules）
- [ ] Step 3: 设计业务逻辑模型（Business Logic Model）
- [ ] Step 4: 生成设计文档

---

## 问题

### 问题 1: 交易记录字段

每笔交易记录需要包含哪些字段？

A) 基础字段：金额、日期、分类、类型（收入/支出）、备注
B) 标准字段：基础字段 + 账户、商户名称、支付方式
C) 完整字段：标准字段 + 标签、图片附件、位置信息
D) 最小字段：仅金额、日期、分类、类型
E) 其他（请在 [Answer]: 标签后描述）

[Answer]:C

---

### 问题 2: 分类体系

收支分类如何设计？

A) 固定分类 - 预设常用分类（餐饮、交通、购物等），用户不可修改
B) 固定+自定义 - 预设分类 + 用户可添加自定义分类
C) 纯自定义 - 用户完全自定义分类
D) 两级分类 - 一级分类（餐饮）+ 二级分类（早餐、午餐、晚餐）
E) 其他（请在 [Answer]: 标签后描述）

[Answer]:B

---

### 问题 3: 账户类型

支持哪些账户类型？

A) 基础类型：银行卡、现金、支付宝、微信
B) 扩展类型：基础 + 信用卡、投资账户
C) 完整类型：扩展 + 借出、借入、储值卡
D) 用户自定义：用户自行创建账户类型
E) 其他（请在 [Answer]: 标签后描述）

[Answer]:C+D

---

### 问题 4: 数据同步策略

本地与云端数据同步采用什么策略？

A) 实时同步 - 每次数据变更立即同步
B) 延迟同步 - 变更后延迟几秒批量同步
C) 手动同步 - 用户手动触发同步
D) 智能同步 - 网络好时实时，网络差时延迟
E) 其他（请在 [Answer]: 标签后描述）

[Answer]:D

---

### 问题 5: 冲突解决

数据冲突时如何解决？

A) 最新优先 - 以最后修改的时间戳为准
B) 云端优先 - 云端数据始终覆盖本地
C) 本地优先 - 本地数据始终覆盖云端
D) 用户选择 - 冲突时提示用户手动选择
E) 其他（请在 [Answer]: 标签后描述）

[Answer]:D

---

## 生成产物

### 必须产物
1. `aidlc-docs/construction/core-data/functional-design/domain-entities.md` - 数据模型定义
2. `aidlc-docs/construction/core-data/functional-design/business-rules.md` - 业务规则
3. `aidlc-docs/construction/core-data/functional-design/business-logic-model.md` - 业务逻辑模型
