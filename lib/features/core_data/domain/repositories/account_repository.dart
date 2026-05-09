import '../models/account.dart';

abstract class AccountRepository {
  Future<Account> create(Account account);
  Future<Account> update(Account account);
  Future<void> delete(String id);
  Future<Account?> getById(String id);
  Future<List<Account>> getAll({bool includeArchived = false});
  Future<void> updateBalance(String accountId, double delta);
  Future<void> recalculateBalance(String accountId);
}
