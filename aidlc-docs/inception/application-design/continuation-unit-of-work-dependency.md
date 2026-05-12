# 续建单元依赖矩阵

## 依赖关系图

```
Unit 1-5 (已完成)
    ↓
Unit 6: UI 补全
    ↓
Unit 7: 数据可视化
    ↓
Unit 8: 通知与语音
    ↓
Unit 9: 完善增强
```

## 详细依赖矩阵

| 单元 | 依赖的已完成单元 | 依赖的续建单元 | 说明 |
|------|-----------------|---------------|------|
| Unit 6 | Unit 1 (数据层), Unit 2 (记账服务), Unit 3 (审核服务), Unit 5 (账户预算) | 无 | 调用已有 Service/Manager 的方法 |
| Unit 7 | Unit 1 (数据层), Unit 4 (报表引擎) | 无 | 使用 ReportEngine 数据，fl_chart 渲染 |
| Unit 8 | Unit 1 (数据层), Unit 2 (NLP引擎), Unit 5 (预算管理) | 无 | 通知解析后调用 NlpEngine + RecordingService |
| Unit 9 | Unit 1 (数据层) | Unit 6, Unit 7, Unit 8 | 设置页面汇总所有模块配置 |

## 关键依赖说明

### Unit 6 依赖
- `RecordingService.manualRecord()` → 手动记账页面
- `RecordingService.updateRecord()` / `deleteRecord()` → 记录详情/编辑
- `AccountManager.transfer()` → 转账对话框
- `AuditService.getDuplicates()` / `mergeDuplicates()` → 重复检测
- `AuditService.confirmTransfer()` → 转账确认
- `BudgetManager.setMonthlyBudget()` / `setCategoryBudget()` → 预算设置
- `BudgetManager.getBudgetStatus()` → 预算进度

### Unit 7 依赖
- `ReportEngine.generateTrend()` → 趋势折线图数据
- `ReportEngine.generateCategoryStats()` → 分类饼图数据
- `ReportService.getTrend()` / `getCategoryStats()` → 数据获取

### Unit 8 依赖
- `NlpEngine.parse()` → 通知文本解析
- `RecordingService.createFromNotification()` → 自动记账
- `BudgetManager.checkOverspend()` → 超支检测
- notification_listener 包 → Android 通知监听
- speech_to_text 包 → 语音识别

### Unit 9 依赖
- 所有 Unit 6-8 的页面和功能
- 设置页面需要访问各模块的配置接口
