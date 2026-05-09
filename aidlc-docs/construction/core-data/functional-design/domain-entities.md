# 领域实体定义

## 实体关系图

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│    User     │     │  Category   │     │   Account   │
│             │     │             │     │             │
│ id          │     │ id          │     │ id          │
│ email       │     │ name        │     │ name        │
│ phone       │     │ icon        │     │ type        │
│ displayName │     │ parentId    │────▶│ balance     │
│ isAnonymous │     │ isDefault   │     │ currency    │
│ createdAt   │     │ userId      │     │ icon        │
└──────┬──────┘     └─────────────┘     │ isDefault   │
       │                                 │ userId      │
       │            ┌─────────────┐     └──────┬──────┘
       │            │ Transaction │            │
       │            │             │            │
       ├───────────▶│ id          │◀───────────┤
       │            │ amount      │            │
       │            │ type        │     ┌──────▼──────┐
       │            │ categoryId  │     │   Budget    │
       │            │ accountId   │     │             │
       │            │ merchant    │     │ id          │
       │            │ note        │     │ month       │
       │            │ tags[]      │     │ categoryId  │
       │            │ images[]    │     │ amount      │
       │            │ location    │     │ userId      │
       │            │ source      │     └─────────────┘
       │            │ status      │
       │            │ createdAt   │     ┌─────────────┐
       │            │ updatedAt   │     │AuditQueue   │
       │            │ userId      │     │             │
       │            └─────────────┘     │ id          │
       │                                 │ transactionId│
       │            ┌─────────────┐     │ type        │
       │            │NlpPreference│     │ status      │
       │            │             │     │ reason      │
       └───────────▶│ id          │     │ createdAt   │
                    │ keyword     │     └─────────────┘
                    │ category    │
                    │ userId      │     ┌─────────────┐
                    └─────────────┘     │   Tag       │
                                        │             │
                                        │ id          │
                                        │ name        │
                                        │ userId      │
                                        └─────────────┘
```

---

## 实体详情

### 1. User（用户）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | UUID | 主键 |
| email | String? | 邮箱（可选） |
| phone | String? | 手机号（可选） |
| displayName | String | 显示名称 |
| isAnonymous | bool | 是否匿名用户 |
| avatarUrl | String? | 头像URL |
| preferredLanguage | String | 首选语言（zh/en） |
| createdAt | DateTime | 创建时间 |
| updatedAt | DateTime | 更新时间 |

---

### 2. Transaction（交易记录）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | UUID | 主键 |
| amount | Decimal | 金额（正数） |
| type | TransactionType | 类型：income/expense/transfer |
| categoryId | UUID | 关联分类ID |
| accountId | UUID | 关联账户ID |
| toAccountId | UUID? | 转入账户ID（仅转账类型） |
| merchant | String? | 商户名称 |
| note | String? | 备注 |
| tags | List\<String\> | 标签列表 |
| images | List\<String\> | 图片附件路径列表 |
| location | Location? | 位置信息 |
| source | TransactionSource | 来源：manual/notification/nlp |
| status | TransactionStatus | 状态：pending/confirmed/rejected |
| auditNote | String? | 审核备注 |
| notificationId | String? | 关联通知ID（来自通知的记录） |
| createdAt | DateTime | 创建时间 |
| updatedAt | DateTime | 更新时间 |
| userId | UUID | 所属用户ID |

#### TransactionType 枚举
```dart
enum TransactionType {
  income,    // 收入
  expense,   // 支出
  transfer,  // 转账
}
```

#### TransactionSource 枚举
```dart
enum TransactionSource {
  manual,       // 手动输入
  nlp,          // 自然语言解析
  notification, // 通知自动记录
}
```

#### TransactionStatus 枚举
```dart
enum TransactionStatus {
  pending,   // 待审核
  confirmed, // 已确认
  rejected,  // 已拒绝
}
```

#### Location（位置信息）
```dart
class Location {
  final double latitude;
  final double longitude;
  final String? address;
}
```

---

### 3. Category（分类）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | UUID | 主键 |
| name | String | 分类名称 |
| icon | String | 图标标识 |
| color | String | 颜色值 |
| parentId | UUID? | 父分类ID（null为一级分类） |
| type | TransactionType | 适用类型：income/expense |
| isDefault | bool | 是否预设分类 |
| sortOrder | int | 排序序号 |
| userId | UUID? | 所属用户ID（null为系统预设） |

#### 预设分类（支出）
- 餐饮（早餐/午餐/晚餐/零食/饮料）
- 交通（公交/地铁/打车/加油/停车）
- 购物（日用品/服装/数码/家居）
- 居家（房租/水电/物业/维修）
- 娱乐（电影/游戏/运动/旅行）
- 医疗（门诊/药品/体检）
- 教育（课程/书籍/培训）
- 通讯（话费/网费）
- 人情（礼物/红包/请客）
- 其他支出

#### 预设分类（收入）
- 工资
- 奖金
- 投资收益
- 兼职
- 红包
- 退款
- 其他收入

---

### 4. Account（账户）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | UUID | 主键 |
| name | String | 账户名称 |
| type | AccountType | 账户类型 |
| balance | Decimal | 当前余额 |
| currency | String | 货币类型（CNY） |
| icon | String | 图标标识 |
| color | String | 颜色值 |
| isDefault | bool | 是否默认账户 |
| isArchived | bool | 是否已归档 |
| creditLimit | Decimal? | 信用额度（仅信用卡） |
| billingDay | int? | 账单日（仅信用卡） |
| userId | UUID | 所属用户ID |
| createdAt | DateTime | 创建时间 |
| updatedAt | DateTime | 更新时间 |

#### AccountType 枚举
```dart
enum AccountType {
  bank,      // 银行卡
  cash,      // 现金
  alipay,    // 支付宝
  wechat,    // 微信
  credit,    // 信用卡
  invest,    // 投资账户
  lend,      // 借出
  borrow,    // 借入
  stored,    // 储值卡
  custom,    // 用户自定义
}
```

---

### 5. Budget（预算）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | UUID | 主键 |
| month | String | 月份（格式：2024-01） |
| categoryId | UUID? | 分类ID（null为总预算） |
| amount | Decimal | 预算金额 |
| userId | UUID | 所属用户ID |
| createdAt | DateTime | 创建时间 |
| updatedAt | DateTime | 更新时间 |

---

### 6. AuditQueue（审核队列）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | UUID | 主键 |
| transactionId | UUID | 关联交易记录ID |
| type | AuditType | 审核类型 |
| status | AuditStatus | 审核状态 |
| reason | String | 审核原因 |
| duplicateGroupId | UUID? | 重复组ID（重复检测时） |
| transferPairId | UUID? | 转账配对ID（转账识别时） |
| createdAt | DateTime | 创建时间 |
| updatedAt | DateTime | 更新时间 |

#### AuditType 枚举
```dart
enum AuditType {
  autoRecord,     // 自动记录待审核
  duplicate,      // 重复检测
  missing,        // 缺失检测
  transfer,       // 转账识别
  anomaly,        // 异常标记
}
```

#### AuditStatus 枚举
```dart
enum AuditStatus {
  pending,   // 待审核
  approved,  // 已通过
  rejected,  // 已拒绝
  merged,    // 已合并（重复记录）
}
```

---

### 7. NlpPreference（NLP偏好）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | UUID | 主键 |
| keyword | String | 关键词 |
| categoryId | UUID | 推荐分类ID |
| accountId | UUID? | 推荐账户ID |
| hitCount | int | 命中次数 |
| userId | UUID | 所属用户ID |
| createdAt | DateTime | 创建时间 |
| updatedAt | DateTime | 更新时间 |

---

### 8. Tag（标签）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | UUID | 主键 |
| name | String | 标签名称 |
| color | String | 颜色值 |
| userId | UUID | 所属用户ID |

---

### 9. NotificationRecord（通知记录）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | UUID | 主键 |
| sourceApp | String | 来源APP（alipay/wechat/bank） |
| rawText | String | 原始通知文本（仅本地存储） |
| parsedAmount | Decimal? | 解析金额 |
| parsedMerchant | String? | 解析商户 |
| parsedTime | DateTime? | 解析时间 |
| transactionId | UUID? | 关联的交易记录ID |
| isProcessed | bool | 是否已处理 |
| userId | UUID | 所属用户ID |
| createdAt | DateTime | 创建时间 |
