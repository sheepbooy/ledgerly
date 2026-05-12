import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ledgerly/features/core_data/domain/models/account.dart';
import 'package:ledgerly/features/core_data/domain/models/transaction.dart';
import 'package:ledgerly/features/core_data/domain/repositories/account_repository.dart';
import 'package:ledgerly/features/core_data/domain/repositories/transaction_repository.dart';
import 'package:ledgerly/features/accounts_budget/domain/managers/account_manager.dart';

class MockAccountRepo extends Mock implements AccountRepository {}
class MockTransactionRepo extends Mock implements TransactionRepository {}

void main() {
  late AccountManager manager;
  late MockAccountRepo mockAccRepo;
  late MockTransactionRepo mockTxRepo;

  setUp(() {
    mockAccRepo = MockAccountRepo();
    mockTxRepo = MockTransactionRepo();
    manager = AccountManager(mockAccRepo, mockTxRepo);
  });

  setUpAll(() {
    registerFallbackValue(Account(
      id: '', name: '', type: AccountType.bank,
      userId: '', createdAt: DateTime.now(), updatedAt: DateTime.now(),
    ));
  });

  final now = DateTime.now();
  Account makeAccount({
    String id = 'acc-1',
    String name = '支付宝',
    AccountType type = AccountType.alipay,
    double balance = 1000,
    bool isArchived = false,
    bool isDefault = false,
  }) => Account(
    id: id, name: name, type: type, balance: balance,
    isArchived: isArchived, isDefault: isDefault,
    userId: 'user1', createdAt: now, updatedAt: now,
  );

  group('AccountManager - getAccounts', () {
    test('should return accounts from repo', () async {
      when(() => mockAccRepo.getAll(includeArchived: false))
          .thenAnswer((_) async => [makeAccount()]);

      final result = await manager.getAccounts();
      expect(result, hasLength(1));
    });

    test('should pass includeArchived flag', () async {
      when(() => mockAccRepo.getAll(includeArchived: true))
          .thenAnswer((_) async => [makeAccount(isArchived: true)]);

      final result = await manager.getAccounts(includeArchived: true);
      expect(result, hasLength(1));
    });
  });

  group('AccountManager - addAccount', () {
    test('should create account with correct fields', () async {
      when(() => mockAccRepo.create(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Account);

      final result = await manager.addAccount(
        name: '微信', type: AccountType.wechat, userId: 'user1',
      );

      expect(result.name, '微信');
      expect(result.type, AccountType.wechat);
      expect(result.balance, 0);
      verify(() => mockAccRepo.create(any())).called(1);
    });

    test('should set initial balance', () async {
      when(() => mockAccRepo.create(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Account);

      final result = await manager.addAccount(
        name: '现金', type: AccountType.cash, userId: 'user1',
        initialBalance: 500,
      );

      expect(result.balance, 500);
    });
  });

  group('AccountManager - deleteAccount', () {
    test('should delete account with no transactions', () async {
      when(() => mockTxRepo.getAll(accountId: 'acc-1')).thenAnswer((_) async => []);
      when(() => mockAccRepo.delete('acc-1')).thenAnswer((_) async {});

      await manager.deleteAccount('acc-1');
      verify(() => mockAccRepo.delete('acc-1')).called(1);
    });

    test('should throw if account has transactions', () async {
      when(() => mockTxRepo.getAll(accountId: 'acc-1')).thenAnswer((_) async => [
        Transaction(
          id: 'tx-1', amount: 100, type: TransactionType.expense,
          categoryId: 'cat-1', accountId: 'acc-1',
          createdAt: now, updatedAt: now, userId: 'user1',
        ),
      ]);

      expect(() => manager.deleteAccount('acc-1'), throwsException);
    });
  });

  group('AccountManager - archiveAccount', () {
    test('should archive account with zero balance', () async {
      final account = makeAccount(balance: 0);
      when(() => mockAccRepo.getById('acc-1')).thenAnswer((_) async => account);
      when(() => mockAccRepo.update(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Account);

      await manager.archiveAccount('acc-1');

      final captured = verify(() => mockAccRepo.update(captureAny())).captured;
      final updated = captured.first as Account;
      expect(updated.isArchived, true);
    });

    test('should throw if balance is not zero', () async {
      final account = makeAccount(balance: 100);
      when(() => mockAccRepo.getById('acc-1')).thenAnswer((_) async => account);

      expect(() => manager.archiveAccount('acc-1'), throwsException);
    });

    test('should throw if account not found', () async {
      when(() => mockAccRepo.getById('nonexistent')).thenAnswer((_) async => null);

      expect(() => manager.archiveAccount('nonexistent'), throwsException);
    });
  });

  group('AccountManager - transfer', () {
    test('should transfer between different accounts', () async {
      final from = makeAccount(id: 'acc-1', balance: 1000);
      final to = makeAccount(id: 'acc-2', name: '微信', type: AccountType.wechat, balance: 500);
      when(() => mockAccRepo.getById('acc-1')).thenAnswer((_) async => from);
      when(() => mockAccRepo.getById('acc-2')).thenAnswer((_) async => to);
      when(() => mockAccRepo.updateBalance(any(), any())).thenAnswer((_) async {});

      await manager.transfer(fromAccountId: 'acc-1', toAccountId: 'acc-2', amount: 200);

      verify(() => mockAccRepo.updateBalance('acc-1', -200)).called(1);
      verify(() => mockAccRepo.updateBalance('acc-2', 200)).called(1);
    });

    test('should throw for same account transfer', () async {
      expect(
        () => manager.transfer(fromAccountId: 'acc-1', toAccountId: 'acc-1', amount: 100),
        throwsException,
      );
    });

    test('should throw for zero or negative amount', () async {
      expect(
        () => manager.transfer(fromAccountId: 'acc-1', toAccountId: 'acc-2', amount: 0),
        throwsException,
      );
      expect(
        () => manager.transfer(fromAccountId: 'acc-1', toAccountId: 'acc-2', amount: -100),
        throwsException,
      );
    });

    test('should throw for insufficient balance (non-credit)', () async {
      final from = makeAccount(id: 'acc-1', balance: 50);
      final to = makeAccount(id: 'acc-2', name: '微信', type: AccountType.wechat);
      when(() => mockAccRepo.getById('acc-1')).thenAnswer((_) async => from);
      when(() => mockAccRepo.getById('acc-2')).thenAnswer((_) async => to);

      expect(
        () => manager.transfer(fromAccountId: 'acc-1', toAccountId: 'acc-2', amount: 100),
        throwsException,
      );
    });

    test('should allow transfer from credit card even with low balance', () async {
      final from = makeAccount(id: 'acc-1', type: AccountType.credit, balance: 0);
      final to = makeAccount(id: 'acc-2', name: '微信', type: AccountType.wechat);
      when(() => mockAccRepo.getById('acc-1')).thenAnswer((_) async => from);
      when(() => mockAccRepo.getById('acc-2')).thenAnswer((_) async => to);
      when(() => mockAccRepo.updateBalance(any(), any())).thenAnswer((_) async {});

      await manager.transfer(fromAccountId: 'acc-1', toAccountId: 'acc-2', amount: 5000);

      verify(() => mockAccRepo.updateBalance('acc-1', -5000)).called(1);
    });
  });

  group('AccountManager - setDefaultAccount', () {
    test('should set target as default and unset others', () async {
      final acc1 = makeAccount(id: 'acc-1', isDefault: true);
      final acc2 = makeAccount(id: 'acc-2', name: '微信', type: AccountType.wechat, isDefault: false);
      when(() => mockAccRepo.getAll()).thenAnswer((_) async => [acc1, acc2]);
      when(() => mockAccRepo.getById('acc-2')).thenAnswer((_) async => acc2);
      when(() => mockAccRepo.update(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Account);

      await manager.setDefaultAccount('acc-2');

      // Should update acc1 to not default, and acc2 to default
      verify(() => mockAccRepo.update(any())).called(greaterThanOrEqualTo(2));
    });
  });
}
