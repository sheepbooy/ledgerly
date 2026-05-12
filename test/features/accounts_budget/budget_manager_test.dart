import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ledgerly/features/core_data/domain/models/budget.dart';
import 'package:ledgerly/features/core_data/domain/repositories/budget_repository.dart';
import 'package:ledgerly/features/accounts_budget/domain/managers/budget_manager.dart';

class MockBudgetRepo extends Mock implements BudgetRepository {}

void main() {
  late BudgetManager manager;
  late MockBudgetRepo mockRepo;

  setUp(() {
    mockRepo = MockBudgetRepo();
    manager = BudgetManager(mockRepo);
  });

  setUpAll(() {
    registerFallbackValue(Budget(
      id: '', month: '', amount: 0, userId: '',
      createdAt: DateTime.now(), updatedAt: DateTime.now(),
    ));
  });

  final now = DateTime.now();

  group('BudgetManager - setMonthlyBudget', () {
    test('should create new budget if not exists', () async {
      when(() => mockRepo.getByMonthAndCategory('2024-01', null)).thenAnswer((_) async => null);
      when(() => mockRepo.create(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Budget);

      await manager.setMonthlyBudget(month: '2024-01', amount: 5000, userId: 'user1');

      verify(() => mockRepo.create(any())).called(1);
    });

    test('should update existing budget', () async {
      final existing = Budget(
        id: 'b-1', month: '2024-01', amount: 3000,
        userId: 'user1', createdAt: now, updatedAt: now,
      );
      when(() => mockRepo.getByMonthAndCategory('2024-01', null)).thenAnswer((_) async => existing);
      when(() => mockRepo.update(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Budget);

      await manager.setMonthlyBudget(month: '2024-01', amount: 5000, userId: 'user1');

      final captured = verify(() => mockRepo.update(captureAny())).captured;
      final updated = captured.first as Budget;
      expect(updated.amount, 5000);
    });

    test('should throw for zero amount', () async {
      expect(
        () => manager.setMonthlyBudget(month: '2024-01', amount: 0, userId: 'user1'),
        throwsException,
      );
    });

    test('should throw for negative amount', () async {
      expect(
        () => manager.setMonthlyBudget(month: '2024-01', amount: -100, userId: 'user1'),
        throwsException,
      );
    });
  });

  group('BudgetManager - setCategoryBudget', () {
    test('should create new category budget', () async {
      when(() => mockRepo.getByMonthAndCategory('2024-01', 'cat-food')).thenAnswer((_) async => null);
      when(() => mockRepo.create(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Budget);

      await manager.setCategoryBudget(
        month: '2024-01', categoryId: 'cat-food', amount: 2000, userId: 'user1',
      );

      final captured = verify(() => mockRepo.create(captureAny())).captured;
      final created = captured.first as Budget;
      expect(created.categoryId, 'cat-food');
      expect(created.amount, 2000);
    });

    test('should throw for zero amount', () async {
      expect(
        () => manager.setCategoryBudget(month: '2024-01', categoryId: 'cat-food', amount: 0, userId: 'user1'),
        throwsException,
      );
    });
  });

  group('BudgetManager - getBudgetStatus', () {
    test('should calculate status with no overspend', () async {
      final budgets = [
        Budget(id: 'b-1', month: '2024-01', amount: 5000, userId: 'user1', createdAt: now, updatedAt: now),
      ];
      when(() => mockRepo.getByMonth('2024-01')).thenAnswer((_) async => budgets);
      when(() => mockRepo.getSpentAmount('2024-01', null)).thenAnswer((_) async => 3000);

      final statuses = await manager.getBudgetStatus('2024-01');

      expect(statuses, hasLength(1));
      expect(statuses.first.budgetAmount, 5000);
      expect(statuses.first.spentAmount, 3000);
      expect(statuses.first.remaining, 2000);
      expect(statuses.first.isOverspent, false);
      expect(statuses.first.isWarning, false);
    });

    test('should detect warning at 80%', () async {
      final budgets = [
        Budget(id: 'b-1', month: '2024-01', amount: 1000, userId: 'user1', createdAt: now, updatedAt: now),
      ];
      when(() => mockRepo.getByMonth('2024-01')).thenAnswer((_) async => budgets);
      when(() => mockRepo.getSpentAmount('2024-01', null)).thenAnswer((_) async => 850);

      final statuses = await manager.getBudgetStatus('2024-01');

      expect(statuses.first.isWarning, true);
      expect(statuses.first.isOverspent, false);
    });

    test('should detect overspend at 100%', () async {
      final budgets = [
        Budget(id: 'b-1', month: '2024-01', amount: 1000, userId: 'user1', createdAt: now, updatedAt: now),
      ];
      when(() => mockRepo.getByMonth('2024-01')).thenAnswer((_) async => budgets);
      when(() => mockRepo.getSpentAmount('2024-01', null)).thenAnswer((_) async => 1200);

      final statuses = await manager.getBudgetStatus('2024-01');

      expect(statuses.first.isOverspent, true);
      expect(statuses.first.remaining, -200);
    });
  });

  group('BudgetManager - checkOverspend', () {
    test('should return overspend alerts', () async {
      final budgets = [
        Budget(id: 'b-1', month: '2024-01', amount: 1000, userId: 'user1', createdAt: now, updatedAt: now),
      ];
      when(() => mockRepo.getByMonth('2024-01')).thenAnswer((_) async => budgets);
      when(() => mockRepo.getSpentAmount('2024-01', null)).thenAnswer((_) async => 1500);

      final alerts = await manager.checkOverspend('2024-01');

      expect(alerts, hasLength(1));
      expect(alerts.first.overspendAmount, 500);
    });

    test('should return empty when no overspend', () async {
      final budgets = [
        Budget(id: 'b-1', month: '2024-01', amount: 1000, userId: 'user1', createdAt: now, updatedAt: now),
      ];
      when(() => mockRepo.getByMonth('2024-01')).thenAnswer((_) async => budgets);
      when(() => mockRepo.getSpentAmount('2024-01', null)).thenAnswer((_) async => 500);

      final alerts = await manager.checkOverspend('2024-01');
      expect(alerts, isEmpty);
    });
  });

  group('BudgetManager - getWarnings', () {
    test('should return warning alerts (80-100%)', () async {
      final budgets = [
        Budget(id: 'b-1', month: '2024-01', amount: 1000, userId: 'user1', createdAt: now, updatedAt: now),
      ];
      when(() => mockRepo.getByMonth('2024-01')).thenAnswer((_) async => budgets);
      when(() => mockRepo.getSpentAmount('2024-01', null)).thenAnswer((_) async => 900);

      final warnings = await manager.getWarnings('2024-01');

      expect(warnings, hasLength(1));
      expect(warnings.first.budgetAmount, 1000);
      expect(warnings.first.spentAmount, 900);
    });

    test('should not include overspent items in warnings', () async {
      final budgets = [
        Budget(id: 'b-1', month: '2024-01', amount: 1000, userId: 'user1', createdAt: now, updatedAt: now),
      ];
      when(() => mockRepo.getByMonth('2024-01')).thenAnswer((_) async => budgets);
      when(() => mockRepo.getSpentAmount('2024-01', null)).thenAnswer((_) async => 1100);

      final warnings = await manager.getWarnings('2024-01');
      expect(warnings, isEmpty);
    });
  });

  group('BudgetManager - deleteBudget', () {
    test('should delete budget by id', () async {
      when(() => mockRepo.delete('b-1')).thenAnswer((_) async {});

      await manager.deleteBudget('b-1');
      verify(() => mockRepo.delete('b-1')).called(1);
    });
  });
}
