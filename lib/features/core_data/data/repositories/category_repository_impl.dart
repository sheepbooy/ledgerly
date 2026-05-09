import 'package:uuid/uuid.dart';

import '../../domain/models/category.dart';
import '../../domain/models/transaction.dart';
import '../../domain/repositories/category_repository.dart';
import '../local/app_database.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  CategoryRepositoryImpl(this._db);

  Category _fromDbData(dynamic data) {
    return Category(
      id: data.id as String,
      name: data.name as String,
      icon: data.icon as String,
      color: data.color as String,
      parentId: data.parentId as String?,
      type: TransactionType.values.byName(data.type as String),
      isDefault: data.isDefault as bool,
      sortOrder: data.sortOrder as int,
      userId: data.userId as String?,
    );
  }

  @override
  Future<Category> create(Category category) async {
    final id = category.id.isEmpty ? _uuid.v4() : category.id;
    final c = category.copyWith(id: id);
    await _db.insertCategory(CategoriesCompanion.insert(
      id: c.id,
      name: c.name,
      icon: Value(c.icon),
      color: Value(c.color),
      parentId: Value(c.parentId),
      type: c.type.name,
      isDefault: Value(c.isDefault),
      sortOrder: Value(c.sortOrder),
      userId: Value(c.userId),
    ));
    return c;
  }

  @override
  Future<Category> update(Category category) async {
    await _db.updateCategory(CategoriesCompanion.insert(
      id: category.id,
      name: category.name,
      icon: Value(category.icon),
      color: Value(category.color),
      parentId: Value(category.parentId),
      type: category.type.name,
      isDefault: Value(category.isDefault),
      sortOrder: Value(category.sortOrder),
      userId: Value(category.userId),
    ));
    return category;
  }

  @override
  Future<void> delete(String id) async {
    await _db.deleteCategory(id);
  }

  @override
  Future<Category?> getById(String id) async {
    final data = await _db.getCategoryById(id);
    return data != null ? _fromDbData(data) : null;
  }

  @override
  Future<List<Category>> getAll({
    TransactionType? type,
    String? parentId,
  }) async {
    final results = await _db.getAllCategories(
      type: type?.name,
      parentId: parentId,
    );
    return results.map(_fromDbData).toList();
  }

  @override
  Future<List<Category>> getDefaults() async {
    final results = await _db.getAllCategories();
    return results.where((c) => c.isDefault).map(_fromDbData).toList();
  }
}
