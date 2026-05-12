import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/features/accounts_budget/domain/managers/budget_manager.dart';
import 'package:ledgerly/features/accounts_budget/domain/services/budget_notification_service.dart';
import 'package:ledgerly/features/core_data/domain/models/budget.dart';
import 'package:ledgerly/features/core_data/domain/repositories/budget_repository.dart';

class _FakeBudgetRepo implements BudgetRepository {
  final List<Budget> _budgets;
  final Map<String, double> _spent;

  _FakeBudgetRepo(this._budgets, this._spent);

  @override
  Future<Budget> create(Budget budget) async => budget;
  @override
  Future<Budget> update(Budget budget) async => budget;
  @override
  Future<void> delete(String id) async {}
  @override
  Future<List<Budget>> getByMonth(String month) async =>
      _budgets.where((b) => b.month == month).toList();
  @override
  Future<Budget?> getByMonthAndCategory(String month, String? categoryId) async =>
      _budgets.where((b) => b.month == month && b.categoryId == categoryId).firstOrNull;
  @override
  Future<double> getSpentAmount(String month, String? categoryId) async =>
      _spent['${month}_$categoryId'] ?? 0;
}

void main() {
  group('BudgetNotificationService', () {
    test('should detect overspend notifications', () async {
      final now = DateTime.now();
      final budgets = [
        Budget(
          id: 'b1', userId: 'u1', month: '2026-05',
          categoryId: null, amount: 5000,
          createdAt: now, updatedAt: now,
        ),
      ];
      final spent = {'2026-05_null': 6000.0}; // Over budget

      final repo = _FakeBudgetRepo(budgets, spent);
      final manager = BudgetManager(repo);
      final service = BudgetNotificationService(manager);

      final notifications = await service.checkAndNotify('2026-05');

      expect(notifications, isNotEmpty);
      expect(notifications.first.level, BudgetAlertLevel.overspend);
      expect(notifications.first.title, '预算超支提醒');
    });

    test('should detect warning notifications at 80%', () async {
      final now = DateTime.now();
      final budgets = [
        Budget(
          id: 'b1', userId: 'u1', month: '2026-05',
          categoryId: 'cat1', amount: 2000,
          createdAt: now, updatedAt: now,
        ),
      ];
      final spent = {'2026-05_cat1': 1700.0}; // 85%

      final repo = _FakeBudgetRepo(budgets, spent);
      final manager = BudgetManager(repo);
      final service = BudgetNotificationService(manager);

      final notifications = await service.checkAndNotify('2026-05');

      expect(notifications, isNotEmpty);
      expect(notifications.first.level, BudgetAlertLevel.warning);
    });

    test('should return empty when under budget', () async {
      final now = DateTime.now();
      final budgets = [
        Budget(
          id: 'b1', userId: 'u1', month: '2026-05',
          categoryId: null, amount: 5000,
          createdAt: now, updatedAt: now,
        ),
      ];
      final spent = {'2026-05_null': 2000.0}; // 40% - no alert

      final repo = _FakeBudgetRepo(budgets, spent);
      final manager = BudgetManager(repo);
      final service = BudgetNotificationService(manager);

      final notifications = await service.checkAndNotify('2026-05');

      expect(notifications, isEmpty);
    });

    test('should accumulate pending notifications', () async {
      final now = DateTime.now();
      final budgets = [
        Budget(
          id: 'b1', userId: 'u1', month: '2026-05',
          categoryId: null, amount: 5000,
          createdAt: now, updatedAt: now,
        ),
      ];
      final spent = {'2026-05_null': 6000.0};

      final repo = _FakeBudgetRepo(budgets, spent);
      final manager = BudgetManager(repo);
      final service = BudgetNotificationService(manager);

      await service.checkAndNotify('2026-05');
      expect(service.pendingNotifications, isNotEmpty);

      service.clearPendingNotifications();
      expect(service.pendingNotifications, isEmpty);
    });
  });
}
