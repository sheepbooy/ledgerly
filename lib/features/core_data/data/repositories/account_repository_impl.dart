import 'package:uuid/uuid.dart';

import '../../domain/models/account.dart';
import '../../domain/repositories/account_repository.dart';
import '../local/app_database.dart';

class AccountRepositoryImpl implements AccountRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  AccountRepositoryImpl(this._db);

  Account _fromDbData(dynamic data) {
    return Account(
      id: data.id as String,
      name: data.name as String,
      type: AccountType.values.byName(data.type as String),
      balance: data.balance as double,
      currency: data.currency as String,
      icon: data.icon as String,
      color: data.color as String,
      isDefault: data.isDefault as bool,
      isArchived: data.isArchived as bool,
      creditLimit: data.creditLimit as double?,
      billingDay: data.billingDay as int?,
      userId: data.userId as String,
      createdAt: data.createdAt as DateTime,
      updatedAt: data.updatedAt as DateTime,
    );
  }

  @override
  Future<Account> create(Account account) async {
    final id = account.id.isEmpty ? _uuid.v4() : account.id;
    final a = account.copyWith(
      id: id,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    await _db.insertAccount(AccountsCompanion.insert(
      id: a.id,
      name: a.name,
      type: a.type.name,
      balance: Value(a.balance),
      currency: Value(a.currency),
      icon: Value(a.icon),
      color: Value(a.color),
      isDefault: Value(a.isDefault),
      isArchived: Value(a.isArchived),
      creditLimit: Value(a.creditLimit),
      billingDay: Value(a.billingDay),
      userId: a.userId,
      createdAt: a.createdAt,
      updatedAt: a.updatedAt,
    ));
    return a;
  }

  @override
  Future<Account> update(Account account) async {
    final a = account.copyWith(updatedAt: DateTime.now());
    await _db.updateAccount(AccountsCompanion.insert(
      id: a.id,
      name: a.name,
      type: a.type.name,
      balance: Value(a.balance),
      currency: Value(a.currency),
      icon: Value(a.icon),
      color: Value(a.color),
      isDefault: Value(a.isDefault),
      isArchived: Value(a.isArchived),
      creditLimit: Value(a.creditLimit),
      billingDay: Value(a.billingDay),
      userId: a.userId,
      createdAt: a.createdAt,
      updatedAt: a.updatedAt,
    ));
    return a;
  }

  @override
  Future<void> delete(String id) async {
    await _db.deleteAccount(id);
  }

  @override
  Future<Account?> getById(String id) async {
    final data = await _db.getAccountById(id);
    return data != null ? _fromDbData(data) : null;
  }

  @override
  Future<List<Account>> getAll({bool includeArchived = false}) async {
    final results = await _db.getAllAccounts(includeArchived: includeArchived);
    return results.map(_fromDbData).toList();
  }

  @override
  Future<void> updateBalance(String accountId, double delta) async {
    await _db.updateAccountBalance(accountId, delta);
  }

  @override
  Future<void> recalculateBalance(String accountId) async {
    // TODO: 遍历所有交易记录重新计算余额
  }
}
