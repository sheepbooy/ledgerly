import 'package:uuid/uuid.dart';

import '../../domain/models/budget.dart';
import '../../domain/repositories/budget_repository.dart';
import '../local/app_database.dart';

class BudgetRepositoryImpl implements BudgetRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  BudgetRepositoryImpl(this._db);

  Budget _fromDbData(dynamic data) {
    return Budget(
      id: data.id as String,
      month: data.month as String,
      categoryId: data.categoryId as String?,
      amount: data.amount as double,
      userId: data.userId as String,
      createdAt: data.createdAt as DateTime,
      updatedAt: data.updatedAt as DateTime,
    );
  }

  @override
  Future<Budget> create(Budget budget) async {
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
  Future<Budget> update(Budget budget) async {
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
  Future<List<Budget>> getByMonth(String month) async {
    final results = await _db.getBudgetsByMonth(month);
    return results.map(_fromDbData).toList();
  }

  @override
  Future<Budget?> getByMonthAndCategory(
      String month, String? categoryId) async {
    final data = await _db.getBudgetByMonthAndCategory(month, categoryId);
    return data != null ? _fromDbData(data) : null;
  }

  @override
  Future<double> getSpentAmount(String month, String? categoryId) async {
    // 解析月份获取起止时间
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
