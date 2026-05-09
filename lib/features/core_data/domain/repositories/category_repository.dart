import '../models/category.dart';
import '../models/transaction.dart';

abstract class CategoryRepository {
  Future<Category> create(Category category);
  Future<Category> update(Category category);
  Future<void> delete(String id);
  Future<Category?> getById(String id);
  Future<List<Category>> getAll({
    TransactionType? type,
    String? parentId,
  });
  Future<List<Category>> getDefaults();
}
