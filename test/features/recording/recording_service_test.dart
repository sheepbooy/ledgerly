import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ledgerly/features/core_data/domain/models/transaction.dart';
import 'package:ledgerly/features/core_data/domain/models/account.dart';
import 'package:ledgerly/features/core_data/domain/models/category.dart';
import 'package:ledgerly/features/core_data/domain/repositories/transaction_repository.dart';
import 'package:ledgerly/features/core_data/domain/repositories/account_repository.dart';
import 'package:ledgerly/features/core_data/domain/repositories/category_repository.dart';
import 'package:ledgerly/features/recording/data/nlp/nlp_engine.dart';
import 'package:ledgerly/features/recording/domain/services/recording_service.dart';

class MockTransactionRepo extends Mock implements TransactionRepository {}
class MockAccountRepo extends Mock implements AccountRepository {}
class MockCategoryRepo extends Mock implements CategoryRepository {}
class MockNlpEngine extends Mock implements NlpEngine {}

void main() {
  late RecordingService service;
  late MockTransactionRepo mockTxRepo;
  late MockAccountRepo mockAccRepo;
  late MockCategoryRepo mockCatRepo;
  late MockNlpEngine mockNlp;

  setUpAll(() {
    registerFallbackValue(Transaction(
      id: '', amount: 0, type: TransactionType.expense,
      categoryId: '', accountId: '', createdAt: DateTime.now(),
      updatedAt: DateTime.now(), userId: '',
    ));
  });

  setUp(() {
    mockTxRepo = MockTransactionRepo();
    mockAccRepo = MockAccountRepo();
    mockCatRepo = MockCategoryRepo();
    mockNlp = MockNlpEngine();
    service = RecordingService(mockTxRepo, mockAccRepo, mockCatRepo, mockNlp);
  });

  final now = DateTime.now();
  final sampleAccount = Account(
    id: 'acc-1', name: '支付宝', type: AccountType.alipay,
    balance: 1000, userId: 'user1', createdAt: now, updatedAt: now,
  );
  final sampleCategory = Category(
    id: 'cat-1', name: '餐饮', type: TransactionType.expense,
  );

  group('RecordingService - quickRecord', () {
    test('should create transaction from NLP input', () async {
      when(() => mockNlp.parse('午饭花了35元')).thenReturn(ParseResult(
        amount: 35,
        type: TransactionType.expense,
        categoryId: '餐饮',
        accountId: 'alipay',
      ));
      when(() => mockCatRepo.getAll()).thenAnswer((_) async => [sampleCategory]);
      when(() => mockAccRepo.getAll()).thenAnswer((_) async => [sampleAccount]);
      when(() => mockTxRepo.create(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Transaction);
      when(() => mockAccRepo.updateBalance(any(), any())).thenAnswer((_) async {});

      final result = await service.quickRecord('午饭花了35元', 'user1');

      expect(result.amount, 35);
      expect(result.type, TransactionType.expense);
      expect(result.source, TransactionSource.nlp);
      verify(() => mockTxRepo.create(any())).called(1);
      verify(() => mockAccRepo.updateBalance('acc-1', -35)).called(1);
    });

    test('should throw if amount cannot be parsed', () async {
      when(() => mockNlp.parse('没有金额')).thenReturn(ParseResult());

      expect(
        () => service.quickRecord('没有金额', 'user1'),
        throwsException,
      );
    });

    test('should handle empty category gracefully', () async {
      when(() => mockNlp.parse('花了50块')).thenReturn(ParseResult(
        amount: 50,
        type: TransactionType.expense,
      ));
      when(() => mockCatRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockAccRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockTxRepo.create(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Transaction);

      final result = await service.quickRecord('花了50块', 'user1');
      expect(result.categoryId, '');
    });
  });

  group('RecordingService - manualRecord', () {
    test('should create expense transaction and deduct balance', () async {
      when(() => mockTxRepo.create(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Transaction);
      when(() => mockAccRepo.updateBalance(any(), any())).thenAnswer((_) async {});

      final result = await service.manualRecord(
        amount: 100,
        type: TransactionType.expense,
        categoryId: 'cat-1',
        accountId: 'acc-1',
        userId: 'user1',
      );

      expect(result.amount, 100);
      expect(result.type, TransactionType.expense);
      expect(result.source, TransactionSource.manual);
      verify(() => mockAccRepo.updateBalance('acc-1', -100)).called(1);
    });

    test('should create income transaction and add balance', () async {
      when(() => mockTxRepo.create(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Transaction);
      when(() => mockAccRepo.updateBalance(any(), any())).thenAnswer((_) async {});

      final result = await service.manualRecord(
        amount: 5000,
        type: TransactionType.income,
        categoryId: 'cat-salary',
        accountId: 'acc-1',
        userId: 'user1',
      );

      expect(result.type, TransactionType.income);
      verify(() => mockAccRepo.updateBalance('acc-1', 5000)).called(1);
    });

    test('should handle transfer between accounts', () async {
      when(() => mockTxRepo.create(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Transaction);
      when(() => mockAccRepo.updateBalance(any(), any())).thenAnswer((_) async {});

      final result = await service.manualRecord(
        amount: 500,
        type: TransactionType.transfer,
        categoryId: 'cat-transfer',
        accountId: 'acc-1',
        toAccountId: 'acc-2',
        userId: 'user1',
      );

      expect(result.type, TransactionType.transfer);
      verify(() => mockAccRepo.updateBalance('acc-1', -500)).called(1);
      verify(() => mockAccRepo.updateBalance('acc-2', 500)).called(1);
    });
  });

  group('RecordingService - createFromNotification', () {
    test('should create pending transaction from notification', () async {
      when(() => mockAccRepo.getAll()).thenAnswer((_) async => [sampleAccount]);
      when(() => mockCatRepo.getAll()).thenAnswer((_) async => [sampleCategory]);
      when(() => mockTxRepo.create(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Transaction);

      final result = await service.createFromNotification(
        amount: 35,
        merchant: '美团外卖',
        sourceApp: 'alipay',
        userId: 'user1',
      );

      expect(result.status, TransactionStatus.pending);
      expect(result.source, TransactionSource.notification);
      expect(result.amount, 35);
    });
  });

  group('RecordingService - updateRecord', () {
    test('should update amount and adjust balance', () async {
      final existing = Transaction(
        id: 'tx-1', amount: 100, type: TransactionType.expense,
        categoryId: 'cat-1', accountId: 'acc-1',
        source: TransactionSource.manual, status: TransactionStatus.confirmed,
        createdAt: now, updatedAt: now, userId: 'user1',
      );
      when(() => mockTxRepo.getById('tx-1')).thenAnswer((_) async => existing);
      when(() => mockAccRepo.updateBalance(any(), any())).thenAnswer((_) async {});
      when(() => mockTxRepo.update(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Transaction);

      final result = await service.updateRecord('tx-1', amount: 150);

      expect(result.amount, 150);
      // balance change: old was -100, new is -150, delta = -50
      verify(() => mockAccRepo.updateBalance('acc-1', -50)).called(1);
    });

    test('should throw if record not found', () async {
      when(() => mockTxRepo.getById('nonexistent')).thenAnswer((_) async => null);

      expect(
        () => service.updateRecord('nonexistent', amount: 100),
        throwsException,
      );
    });
  });

  group('RecordingService - deleteRecord', () {
    test('should restore balance for confirmed expense', () async {
      final existing = Transaction(
        id: 'tx-1', amount: 100, type: TransactionType.expense,
        categoryId: 'cat-1', accountId: 'acc-1',
        source: TransactionSource.manual, status: TransactionStatus.confirmed,
        createdAt: now, updatedAt: now, userId: 'user1',
      );
      when(() => mockTxRepo.getById('tx-1')).thenAnswer((_) async => existing);
      when(() => mockAccRepo.updateBalance(any(), any())).thenAnswer((_) async {});
      when(() => mockTxRepo.delete('tx-1')).thenAnswer((_) async {});

      await service.deleteRecord('tx-1');

      // expense deletion restores: +100
      verify(() => mockAccRepo.updateBalance('acc-1', 100)).called(1);
      verify(() => mockTxRepo.delete('tx-1')).called(1);
    });

    test('should restore balance for confirmed income', () async {
      final existing = Transaction(
        id: 'tx-2', amount: 5000, type: TransactionType.income,
        categoryId: 'cat-1', accountId: 'acc-1',
        source: TransactionSource.manual, status: TransactionStatus.confirmed,
        createdAt: now, updatedAt: now, userId: 'user1',
      );
      when(() => mockTxRepo.getById('tx-2')).thenAnswer((_) async => existing);
      when(() => mockAccRepo.updateBalance(any(), any())).thenAnswer((_) async {});
      when(() => mockTxRepo.delete('tx-2')).thenAnswer((_) async {});

      await service.deleteRecord('tx-2');

      // income deletion restores: -5000
      verify(() => mockAccRepo.updateBalance('acc-1', -5000)).called(1);
    });

    test('should not adjust balance for pending transaction', () async {
      final existing = Transaction(
        id: 'tx-3', amount: 100, type: TransactionType.expense,
        categoryId: 'cat-1', accountId: 'acc-1',
        source: TransactionSource.notification, status: TransactionStatus.pending,
        createdAt: now, updatedAt: now, userId: 'user1',
      );
      when(() => mockTxRepo.getById('tx-3')).thenAnswer((_) async => existing);
      when(() => mockTxRepo.delete('tx-3')).thenAnswer((_) async {});

      await service.deleteRecord('tx-3');

      verifyNever(() => mockAccRepo.updateBalance(any(), any()));
      verify(() => mockTxRepo.delete('tx-3')).called(1);
    });

    test('should do nothing if record not found', () async {
      when(() => mockTxRepo.getById('nonexistent')).thenAnswer((_) async => null);

      await service.deleteRecord('nonexistent');

      verifyNever(() => mockTxRepo.delete(any()));
    });
  });

  group('RecordingService - previewParse', () {
    test('should return parse result from NLP engine', () {
      final expectedResult = ParseResult(amount: 35, type: TransactionType.expense);
      when(() => mockNlp.parse('午饭35元')).thenReturn(expectedResult);

      final result = service.previewParse('午饭35元');
      expect(result.amount, 35);
    });
  });
}
