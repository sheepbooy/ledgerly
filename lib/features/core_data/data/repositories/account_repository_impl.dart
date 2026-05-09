import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/account.dart' as domain;
import '../../domain/repositories/account_repository.dart';
import '../local/app_database.dart';

class AccountRepositoryImpl implements AccountRepository {
  final AppDatabase _db;
  final _uuid = const Uuid();

  AccountRepositoryImpl(this._db);

  domain.Account _fromDbData(Account data) {
    return domain.Account(
      id: data.id,
      name: data.name,
      type: domain.AccountType.values.byName(data.type),
      balance: data.balance,
      currency: data.currency,
      icon: data.icon,
      color: data.color,
      isDefault: data.isDefault,
      isArchived: data.isArchived,
      creditLimit: data.creditLimit,
      billingDay: data.billingDay,
      userId: data.userId,
      createdAt: data.createdAt,
      updatedAt: data.updatedAt,
    );
  }

  @override
  Future<domain.Account> create(domain.Account account) async {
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
  Future<domain.Account> update(domain.Account account) async {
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
  Future<domain.Account?> getById(String id) async {
    final data = await _db.getAccountById(id);
    return data != null ? _fromDbData(data) : null;
  }

  @override
  Future<List<domain.Account>> getAll({bool includeArchived = false}) async {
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
