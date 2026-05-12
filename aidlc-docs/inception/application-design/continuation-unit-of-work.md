# 续建单元定义

## 单元概览

基于原始 5 个单元已完成核心逻辑，本次续建规划 **4 个新单元**（云同步暂不实现）：

```
开发顺序:
Unit 6: UI 补全 (UI Completion)
    ↓
Unit 7: 数据可视化 (Data Visualization)
    ↓
Unit 8: 通知与语音 (Notification & Voice)
    ↓
Unit 9: 完善增强 (Polish & Settings)
```

---

## Unit 6: UI 补全 (UI Completion)

### 职责
补全所有有后端逻辑但缺 UI 的页面和对话框，实现最小可用的核心流程。

### 包含组件
| 组件 | 类型 | 说明 |
|------|------|------|
| 手动记账页面 | 表现层 | 完整表单：金额、类型、分类、账户、商户、备注、标签、日期时间、地理位置、图片附件 |
| 记录列表页面 | 表现层 | 按时间倒序，支持按日期范围/分类/账户/类型筛选，关键词搜索商户/备注 |
| 记录详情/编辑页面 | 表现层 | 查看记录详情，编辑所有字段，删除记录 |
| 账户转账对话框 | 表现层 | 选择转出/转入账户，输入金额，确认转账 |
| 重复检测对比页面 | 表现层 | 显示重复记录组，对比详情，合并/保留操作 |
| 转账确认对话框 | 表现层 | 显示疑似转账对，确认/取消操作 |
| 预算设置页面 | 表现层 | 设置月度总预算、按分类设置预算、预算模板管理 |
| 预算进度页面 | 表现层 | 分类预算使用进度条、超支预警标识 |

### 依赖
- Unit 1-5 已有的后端逻辑（RecordingService, AuditService, AccountManager, BudgetManager）

### 交付物
- 手动记账完整表单页面
- 记录列表页面（筛选 + 搜索）
- 记录详情/编辑页面
- 账户转账对话框
- 重复检测对比页面
- 转账确认对话框
- 预算设置页面（含模板）
- 预算进度展示页面

---

## Unit 7: 数据可视化 (Data Visualization)

### 职责
使用 fl_chart 实现报表页面的图表展示，替换当前的文字列表。

### 包含组件
| 组件 | 类型 | 说明 |
|------|------|------|
| 趋势折线图 | 表现层 | 收支趋势按日/周/月展示的折线图 |
| 分类饼图 | 表现层 | 分类支出占比的饼图/环形图 |
| 日期范围选择器 | 表现层 | 自定义日期范围选择组件 |

### 依赖
- Unit 4（报表统计 - ReportEngine, ReportService）
- fl_chart 包（已在 pubspec.yaml）

### 交付物
- 收支趋势折线图组件
- 分类占比饼图组件
- 自定义日期范围选择器
- 集成到报表概览页面

---

## Unit 8: 通知与语音 (Notification & Voice)

### 职责
实现通知监听自动记账和语音输入功能。

### 包含组件
| 组件 | 类型 | 说明 |
|------|------|------|
| NotificationListenerService | 数据层 | Android 通知权限管理，系统通知监听 |
| NotificationParser | 数据层 | 支付宝/微信/银行通知文本解析，提取金额、商户、时间 |
| VoiceInputService | 数据层 | speech_to_text 封装，语音转文字 |
| 超支推送通知 | 服务层 | 预算超支时的本地推送通知 |
| 通知源管理页面 | 表现层 | 配置监听哪些 APP 的通知 |
| 语音输入按钮集成 | 表现层 | 快捷记账页面的语音输入按钮 |

### 依赖
- Unit 2（智能记账 - NlpEngine, RecordingService）
- Unit 5（账户预算 - BudgetManager）
- speech_to_text 包（已在 pubspec.yaml）
- notification_listener 包（已在 pubspec.yaml）

### 交付物
- 通知监听服务（Android 平台通道）
- 支付宝/微信/银行通知解析器
- 语音转文字服务
- 超支本地推送通知
- 通知源管理页面
- 语音输入集成

---

## Unit 9: 完善增强 (Polish & Settings)

### 职责
完整设置页面、输入验证、预算模板等完善功能。

### 包含组件
| 组件 | 类型 | 说明 |
|------|------|------|
| 设置页面 | 表现层 | 账户管理、分类管理、审核规则配置、通知源管理、深色模式、数据导出/导入、清除数据 |
| 预算模板服务 | 服务层 | 每月自动生成预算的模板管理 |
| 输入验证框架 | 工具层 | 集中化输入验证（金额、日期、UUID） |
| 默认账户配置 | 服务层 | 默认记账账户设置 |

### 依赖
- Unit 6-8 的所有功能

### 交付物
- 完整设置页面（多级菜单）
- 预算模板 CRUD
- 输入验证工具类
- 默认账户管理

---

## 代码组织结构（新增部分）

```
lib/
├── features/
│   ├── recording/
│   │   └── presentation/
│   │       └── pages/
│   │           ├── manual_record_page.dart      # Unit 6: 手动记账
│   │           ├── record_list_page.dart         # Unit 6: 记录列表
│   │           └── record_detail_page.dart       # Unit 6: 记录详情
│   │
│   ├── audit/
│   │   └── presentation/
│   │       └── pages/
│   │           └── duplicate_detection_page.dart # Unit 6: 重复检测
│   │
│   ├── reports/
│   │   └── presentation/
│   │       └── widgets/
│   │           ├── trend_line_chart.dart         # Unit 7: 趋势折线图
│   │           ├── category_pie_chart.dart       # Unit 7: 分类饼图
│   │           └── date_range_picker.dart        # Unit 7: 日期选择器
│   │
│   ├── notifications/                            # Unit 8: 通知模块
│   │   ├── data/
│   │   │   ├── notification_listener_service.dart
│   │   │   └── notification_parser.dart
│   │   ├── domain/
│   │   │   └── services/
│   │   └── presentation/
│   │       └── pages/
│   │           └── notification_source_page.dart
│   │
│   ├── voice/                                    # Unit 8: 语音模块
│   │   ├── data/
│   │   │   └── voice_input_service.dart
│   │   └── domain/
│   │
│   └── settings/                                 # Unit 9: 设置模块
│       ├── domain/
│       │   ├── services/
│       │   └── models/
│       └── presentation/
│           └── pages/
│               ├── settings_page.dart
│               └── category_management_page.dart
```
