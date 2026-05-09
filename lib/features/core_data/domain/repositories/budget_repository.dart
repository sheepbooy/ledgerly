import '../models/budget.dart';

abstract class BudgetRepository {
  Future<Budget> create(Budget budget);
  Future<Budget> update(Budget budget);
  Future<void> delete(String id);
  Future<List<Budget>> getByMonth(String month);
  Future<Budget?> getByMonthAndCategory(String month, String? categoryId);
  Future<double> getSpentAmount(String month, String? categoryId);
}
