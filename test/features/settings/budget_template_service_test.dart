import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/features/settings/domain/services/budget_template_service.dart';
import 'package:ledgerly/features/core_data/domain/models/budget.dart';
import 'package:ledgerly/features/core_data/domain/repositories/budget_repository.dart';

class _FakeBudgetRepository implements BudgetRepository {
  final List<Budget> _budgets = [];

  @override
  Future<Budget> create(Budget budget) async {
    _budgets.add(budget);
    return budget;
  }

  @override
  Future<Budget> update(Budget budget) async {
    _budgets.removeWhere((b) => b.id == budget.id);
    _budgets.add(budget);
    return budget;
  }

  @override
  Future<void> delete(String id) async {
    _budgets.removeWhere((b) => b.id == id);
  }

  @override
  Future<List<Budget>> getByMonth(String month) async {
    return _budgets.where((b) => b.month == month).toList();
  }

  @override
  Future<Budget?> getByMonthAndCategory(String month, String? categoryId) async {
    return _budgets
        .where((b) => b.month == month && b.categoryId == categoryId)
        .firstOrNull;
  }

  @override
  Future<double> getSpentAmount(String month, String? categoryId) async => 0;
}

void main() {
  late BudgetTemplateService service;
  late _FakeBudgetRepository repo;

  setUp(() {
    repo = _FakeBudgetRepository();
    service = BudgetTemplateService(repo);
  });

  group('BudgetTemplateService', () {
    test('should add and retrieve templates', () {
      const template = BudgetTemplate(
        id: 't1',
        name: '日常模板',
        totalBudget: 5000,
        categoryBudgets: {'cat1': 2000, 'cat2': 1500},
      );

      service.addTemplate(template);
      expect(service.templates, hasLength(1));
      expect(service.getTemplate('t1')?.name, '日常模板');
    });

    test('should remove template', () {
      const template = BudgetTemplate(
        id: 't1',
        name: '模板1',
        totalBudget: 3000,
        categoryBudgets: {},
      );

      service.addTemplate(template);
      service.removeTemplate('t1');
      expect(service.templates, isEmpty);
    });

    test('should apply template to month', () async {
      const template = BudgetTemplate(
        id: 't1',
        name: '月度模板',
        totalBudget: 8000,
        categoryBudgets: {'cat1': 3000, 'cat2': 2000},
      );

      await service.applyTemplate(template, '2026-05');

      final budgets = await repo.getByMonth('2026-05');
      expect(budgets, hasLength(3)); // 1 total + 2 categories

      final total = budgets.where((b) => b.categoryId == null).first;
      expect(total.amount, 8000);

      final cat1 = budgets.where((b) => b.categoryId == 'cat1').first;
      expect(cat1.amount, 3000);
    });

    test('should update existing budgets when applying template', () async {
      // Pre-create a budget
      await repo.create(Budget(
        id: '2026-05_total',
        userId: 'local-user',
        month: '2026-05',
        categoryId: null,
        amount: 5000,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));

      const template = BudgetTemplate(
        id: 't1',
        name: '更新模板',
        totalBudget: 10000,
        categoryBudgets: {},
      );

      await service.applyTemplate(template, '2026-05');

      final budgets = await repo.getByMonth('2026-05');
      final total = budgets.where((b) => b.categoryId == null).first;
      expect(total.amount, 10000);
      expect(budgets, hasLength(1));
    });

    test('should create template from current month budgets', () {
      final now = DateTime.now();
      final budgets = [
        Budget(
          id: 'b1',
          userId: 'user1',
          month: '2026-05',
          categoryId: null,
          amount: 6000,
          createdAt: now,
          updatedAt: now,
        ),
        Budget(
          id: 'b2',
          userId: 'user1',
          month: '2026-05',
          categoryId: 'cat1',
          amount: 2500,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final template = service.createFromCurrentMonth('五月模板', 't2', budgets);

      expect(template.name, '五月模板');
      expect(template.totalBudget, 6000);
      expect(template.categoryBudgets['cat1'], 2500);
      expect(service.templates, hasLength(1));
    });
  });
}
