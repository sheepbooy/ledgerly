import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/budget.dart' as domain;
import '../../domain/repositories/budget_repository.dart';
import '../local/app_database.dart';

class BudgetRepositoryImpl implements BudgetRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  BudgetRepositoryImpl(this._db);

  domain.Budget _fromDbData(Budget data) {
    return domain.Budget(
      id: data.id,
      month: data.month,
      categoryId: data.categoryId,
      amount: data.amount,
      userId: data.userId,
      createdAt: data.createdAt,
      updatedAt: data.updatedAt,
    );
  }

  @override
  Future<domain.Budget> create(domain.Budget budget) async {
    final id = budget.id.isEmpty ? _uuid.v4() : budget.id;
    final b = budget.copyWith(
      id: id,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    await _db.insertBudget(BudgetsCompanion.insert(
      id: b.id,
      month: b.month,
      categoryId: Value(b.categoryId),
      amount: b.amount,
      userId: b.userId,
      createdAt: b.createdAt,
      updatedAt: b.updatedAt,
    ));
    return b;
  }

  @override
  Future<domain.Budget> update(domain.Budget budget) async {
    final b = budget.copyWith(updatedAt: DateTime.now());
    await _db.updateBudget(BudgetsCompanion.insert(
      id: b.id,
      month: b.month,
      categoryId: Value(b.categoryId),
      amount: b.amount,
      userId: b.userId,
      createdAt: b.createdAt,
      updatedAt: b.updatedAt,
    ));
    return b;
  }

  @override
  Future<void> delete(String id) async {
    await _db.deleteBudget(id);
  }

  @override
  Future<List<domain.Budget>> getByMonth(String month) async {
    final results = await _db.getBudgetsByMonth(month);
    return results.map(_fromDbData).toList();
  }

  @override
  Future<domain.Budget?> getByMonthAndCategory(
      String month, String? categoryId) async {
    final data = await _db.getBudgetByMonthAndCategory(month, categoryId);
    return data != null ? _fromDbData(data) : null;
  }

  @override
  Future<double> getSpentAmount(String month, String? categoryId) async {
    final parts = month.split('-');
    final year = int.parse(parts[0]);
    final monthNum = int.parse(parts[1]);
    final start = DateTime(year, monthNum, 1);
    final end = DateTime(year, monthNum + 1, 0, 23, 59, 59);

    if (categoryId != null) {
      final totals = await _db.getTotalByCategory(start, end);
      return totals[categoryId] ?? 0;
    } else {
      return _db.getTotalByType('expense', start, end);
    }
  }
}
