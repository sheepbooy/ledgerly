import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/category.dart' as domain;
import '../../domain/models/transaction.dart';
import '../../domain/repositories/category_repository.dart';
import '../local/app_database.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  CategoryRepositoryImpl(this._db);

  domain.Category _fromDbData(Category data) {
    return domain.Category(
      id: data.id,
      name: data.name,
      icon: data.icon,
      color: data.color,
      parentId: data.parentId,
      type: TransactionType.values.byName(data.type),
      isDefault: data.isDefault,
      sortOrder: data.sortOrder,
      userId: data.userId,
    );
  }

  @override
  Future<domain.Category> create(domain.Category category) async {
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
  Future<domain.Category> update(domain.Category category) async {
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
  Future<domain.Category?> getById(String id) async {
    final data = await _db.getCategoryById(id);
    return data != null ? _fromDbData(data) : null;
  }

  @override
  Future<List<domain.Category>> getAll({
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
  Future<List<domain.Category>> getDefaults() async {
    final results = await _db.getAllCategories();
    return results.where((c) => c.isDefault).map(_fromDbData).toList();
  }
}
