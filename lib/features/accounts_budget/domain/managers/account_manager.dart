import 'package:uuid/uuid.dart';

import '../../../core_data/domain/models/account.dart';
import '../../../core_data/domain/models/transaction.dart';
import '../../../core_data/domain/repositories/account_repository.dart';
import '../../../core_data/domain/repositories/transaction_repository.dart';

class AccountManager {
  final AccountRepository _accountRepo;
  final TransactionRepository _transactionRepo;
  final _uuid = const Uuid();

  AccountManager(this._accountRepo, this._transactionRepo);

  /// 获取所有账户
  Future<List<Account>> getAccounts({bool includeArchived = false}) async {
    return await _accountRepo.getAll(includeArchived: includeArchived);
  }

  /// 添加账户
  Future<Account> addAccount({
    required String name,
    required AccountType type,
    required String userId,
    double initialBalance = 0,
    String currency = 'CNY',
    String icon = '💰',
    String color = '#4CAF50',
    double? creditLimit,
    int? billingDay,
  }) async {
    final now = DateTime.now();
    final account = Account(
      id: _uuid.v4(),
      name: name,
      type: type,
      balance: initialBalance,
      currency: currency,
      icon: icon,
      color: color,
      creditLimit: creditLimit,
      billingDay: billingDay,
      userId: userId,
      createdAt: now,
      updatedAt: now,
    );

    return await _accountRepo.create(account);
  }

  /// 更新账户
  Future<Account> updateAccount(Account account) async {
    return await _accountRepo.update(account);
  }

  /// 删除账户（检查是否有交易记录）
  Future<void> deleteAccount(String id) async {
    final transactions = await _transactionRepo.getAll(accountId: id);
    if (transactions.isNotEmpty) {
      throw Exception('该账户有交易记录，无法删除。请先删除相关交易或归档账户。');
    }
    await _accountRepo.delete(id);
  }

  /// 归档账户
  Future<void> archiveAccount(String id) async {
    final account = await _accountRepo.getById(id);
    if (account == null) {
      throw Exception('账户不存在');
    }

    if (account.balance != 0) {
      throw Exception('归档前余额必须为0');
    }

    final archived = account.copyWith(
      isArchived: true,
      updatedAt: DateTime.now(),
    );
    await _accountRepo.update(archived);
  }

  /// 取消归档
  Future<void> unarchiveAccount(String id) async {
    final account = await _accountRepo.getById(id);
    if (account == null) return;

    final unarchived = account.copyWith(
      isArchived: false,
      updatedAt: DateTime.now(),
    );
    await _accountRepo.update(unarchived);
  }

  /// 设置默认账户
  Future<void> setDefaultAccount(String id) async {
    final accounts = await _accountRepo.getAll();

    // 取消其他账户的默认状态
    for (final account in accounts) {
      if (account.isDefault && account.id != id) {
        await _accountRepo.update(account.copyWith(
          isDefault: false,
          updatedAt: DateTime.now(),
        ));
      }
    }

    // 设置当前账户为默认
    final target = await _accountRepo.getById(id);
    if (target != null) {
      await _accountRepo.update(target.copyWith(
        isDefault: true,
        updatedAt: DateTime.now(),
      ));
    }
  }

  /// 账户间转账
  Future<void> transfer({
    required String fromAccountId,
    required String toAccountId,
    required double amount,
    String? note,
  }) async {
    if (fromAccountId == toAccountId) {
      throw Exception('转出和转入账户不能相同');
    }

    if (amount <= 0) {
      throw Exception('转账金额必须大于0');
    }

    final fromAccount = await _accountRepo.getById(fromAccountId);
    final toAccount = await _accountRepo.getById(toAccountId);

    if (fromAccount == null || toAccount == null) {
      throw Exception('账户不存在');
    }

    // 检查余额（非信用卡）
    if (fromAccount.type != AccountType.credit &&
        fromAccount.balance < amount) {
      throw Exception('账户余额不足');
    }

    // 更新余额
    await _accountRepo.updateBalance(fromAccountId, -amount);
    await _accountRepo.updateBalance(toAccountId, amount);
  }

  /// 重新计算账户余额
  Future<void> recalculateBalance(String accountId) async {
    final transactions = await _transactionRepo.getAll(
      accountId: accountId,
      status: TransactionStatus.confirmed,
    );

    double balance = 0;
    for (final tx in transactions) {
      if (tx.type == TransactionType.income) {
        balance += tx.amount;
      } else if (tx.type == TransactionType.expense) {
        balance -= tx.amount;
      } else if (tx.type == TransactionType.transfer) {
        // 转出
        if (tx.accountId == accountId) {
          balance -= tx.amount;
        }
        // 转入
        if (tx.toAccountId == accountId) {
          balance += tx.amount;
        }
      }
    }

    final account = await _accountRepo.getById(accountId);
    if (account != null) {
      await _accountRepo.update(account.copyWith(
        balance: balance,
        updatedAt: DateTime.now(),
      ));
    }
  }
}
