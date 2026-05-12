import '../managers/budget_manager.dart';

class BudgetNotification {
  final String title;
  final String body;
  final BudgetAlertLevel level;

  const BudgetNotification({
    required this.title,
    required this.body,
    required this.level,
  });
}

enum BudgetAlertLevel { warning, overspend }

class BudgetNotificationService {
  final BudgetManager _budgetManager;
  final List<BudgetNotification> _pendingNotifications = [];

  BudgetNotificationService(this._budgetManager);

  List<BudgetNotification> get pendingNotifications =>
      List.unmodifiable(_pendingNotifications);

  Future<List<BudgetNotification>> checkAndNotify(String month) async {
    final notifications = <BudgetNotification>[];

    // Check overspend alerts
    final overspend = await _budgetManager.checkOverspend(month);
    for (final alert in overspend) {
      notifications.add(BudgetNotification(
        title: '预算超支提醒',
        body: '${alert.categoryName}已超支 ¥${alert.overspendAmount.toStringAsFixed(0)}',
        level: BudgetAlertLevel.overspend,
      ));
    }

    // Check warning alerts (80-100%)
    final warnings = await _budgetManager.getWarnings(month);
    for (final alert in warnings) {
      final pct = (alert.spentAmount / alert.budgetAmount * 100).toStringAsFixed(0);
      notifications.add(BudgetNotification(
        title: '预算预警',
        body: '${alert.categoryName}已使用$pct%',
        level: BudgetAlertLevel.warning,
      ));
    }

    _pendingNotifications.addAll(notifications);
    return notifications;
  }

  void clearPendingNotifications() {
    _pendingNotifications.clear();
  }
}
