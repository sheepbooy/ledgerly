import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ledgerly/features/core_data/domain/models/transaction.dart';
import 'package:ledgerly/features/core_data/domain/repositories/transaction_repository.dart';
import 'package:ledgerly/features/core_data/domain/repositories/account_repository.dart';
import 'package:ledgerly/features/audit/domain/engines/audit_engine.dart';
import 'package:ledgerly/features/audit/domain/services/audit_service.dart';

class MockTransactionRepo extends Mock implements TransactionRepository {}
class MockAccountRepo extends Mock implements AccountRepository {}
class MockAuditEngine extends Mock implements AuditEngine {}

void main() {
  late AuditService service;
  late MockTransactionRepo mockTxRepo;
  late MockAccountRepo mockAccRepo;
  late MockAuditEngine mockEngine;

  setUp(() {
    mockTxRepo = MockTransactionRepo();
    mockAccRepo = MockAccountRepo();
    mockEngine = MockAuditEngine();
    service = AuditService(mockTxRepo, mockAccRepo, mockEngine);
  });

  setUpAll(() {
    registerFallbackValue(Transaction(
      id: '', amount: 0, type: TransactionType.expense,
      categoryId: '', accountId: '', createdAt: DateTime.now(),
      updatedAt: DateTime.now(), userId: '',
    ));
  });

  final now = DateTime.now();
  Transaction makeTx({
    String id = 'tx-1',
    double amount = 100,
    TransactionType type = TransactionType.expense,
    TransactionStatus status = TransactionStatus.pending,
    String accountId = 'acc-1',
  }) => Transaction(
    id: id, amount: amount, type: type, categoryId: 'cat-1',
    accountId: accountId, source: TransactionSource.notification,
    status: status, createdAt: now, updatedAt: now, userId: 'user1',
  );

  group('AuditService - getPendingRecords', () {
    test('should return pending records from repo', () async {
      final pending = [makeTx(id: 'tx-1'), makeTx(id: 'tx-2')];
      when(() => mockTxRepo.getPendingAudit()).thenAnswer((_) async => pending);

      final result = await service.getPendingRecords();
      expect(result, hasLength(2));
    });
  });

  group('AuditService - approveRecord', () {
    test('should confirm transaction and update balance', () async {
      final tx = makeTx();
      when(() => mockTxRepo.getById('tx-1')).thenAnswer((_) async => tx);
      when(() => mockTxRepo.update(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Transaction);
      when(() => mockAccRepo.updateBalance(any(), any())).thenAnswer((_) async {});

      await service.approveRecord('tx-1');

      verify(() => mockTxRepo.update(any())).called(1);
      verify(() => mockAccRepo.updateBalance('acc-1', -100)).called(1);
    });

    test('should apply new amount if provided', () async {
      final tx = makeTx(amount: 100);
      when(() => mockTxRepo.getById('tx-1')).thenAnswer((_) async => tx);
      when(() => mockTxRepo.update(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Transaction);
      when(() => mockAccRepo.updateBalance(any(), any())).thenAnswer((_) async {});

      await service.approveRecord('tx-1', newAmount: 150);

      final captured = verify(() => mockTxRepo.update(captureAny())).captured;
      final updated = captured.first as Transaction;
      expect(updated.amount, 150);
    });

    test('should throw if record not found', () async {
      when(() => mockTxRepo.getById('nonexistent')).thenAnswer((_) async => null);

      expect(() => service.approveRecord('nonexistent'), throwsException);
    });
  });

  group('AuditService - rejectRecord', () {
    test('should mark as rejected with reason', () async {
      final tx = makeTx();
      when(() => mockTxRepo.getById('tx-1')).thenAnswer((_) async => tx);
      when(() => mockTxRepo.update(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Transaction);

      await service.rejectRecord('tx-1', reason: '重复记录');

      final captured = verify(() => mockTxRepo.update(captureAny())).captured;
      final updated = captured.first as Transaction;
      expect(updated.status, TransactionStatus.rejected);
      expect(updated.auditNote, '重复记录');
    });

    test('should do nothing if record not found', () async {
      when(() => mockTxRepo.getById('nonexistent')).thenAnswer((_) async => null);

      await service.rejectRecord('nonexistent');
      verifyNever(() => mockTxRepo.update(any()));
    });
  });

  group('AuditService - batchApprove', () {
    test('should approve multiple records', () async {
      final tx1 = makeTx(id: 'tx-1');
      final tx2 = makeTx(id: 'tx-2', amount: 200);
      when(() => mockTxRepo.getById('tx-1')).thenAnswer((_) async => tx1);
      when(() => mockTxRepo.getById('tx-2')).thenAnswer((_) async => tx2);
      when(() => mockTxRepo.update(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Transaction);
      when(() => mockAccRepo.updateBalance(any(), any())).thenAnswer((_) async {});

      await service.batchApprove(['tx-1', 'tx-2']);

      verify(() => mockTxRepo.update(any())).called(2);
    });
  });

  group('AuditService - batchReject', () {
    test('should reject multiple records', () async {
      final tx1 = makeTx(id: 'tx-1');
      final tx2 = makeTx(id: 'tx-2');
      when(() => mockTxRepo.getById('tx-1')).thenAnswer((_) async => tx1);
      when(() => mockTxRepo.getById('tx-2')).thenAnswer((_) async => tx2);
      when(() => mockTxRepo.update(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Transaction);

      await service.batchReject(['tx-1', 'tx-2'], reason: '批量拒绝');

      verify(() => mockTxRepo.update(any())).called(2);
    });
  });

  group('AuditService - mergeDuplicates', () {
    test('should keep first and reject rest', () async {
      final tx1 = makeTx(id: 'tx-1');
      final tx2 = makeTx(id: 'tx-2');
      final tx3 = makeTx(id: 'tx-3');
      when(() => mockTxRepo.getById('tx-1')).thenAnswer((_) async => tx1);
      when(() => mockTxRepo.getById('tx-2')).thenAnswer((_) async => tx2);
      when(() => mockTxRepo.getById('tx-3')).thenAnswer((_) async => tx3);
      when(() => mockTxRepo.update(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Transaction);
      when(() => mockAccRepo.updateBalance(any(), any())).thenAnswer((_) async {});

      await service.mergeDuplicates(['tx-1', 'tx-2', 'tx-3']);

      // tx-1 approved, tx-2 and tx-3 rejected
      verify(() => mockAccRepo.updateBalance(any(), any())).called(1); // only for approve
    });

    test('should do nothing for single id', () async {
      await service.mergeDuplicates(['tx-1']);
      verifyNever(() => mockTxRepo.getById(any()));
    });
  });

  group('AuditService - confirmTransfer', () {
    test('should convert to transfer and update balances', () async {
      final expense = makeTx(id: 'exp-1', amount: 1000, type: TransactionType.expense, accountId: 'acc-1');
      final income = makeTx(id: 'inc-1', amount: 1000, type: TransactionType.income, accountId: 'acc-2');
      when(() => mockTxRepo.getById('exp-1')).thenAnswer((_) async => expense);
      when(() => mockTxRepo.getById('inc-1')).thenAnswer((_) async => income);
      when(() => mockTxRepo.update(any())).thenAnswer((inv) async => inv.positionalArguments[0] as Transaction);
      when(() => mockAccRepo.updateBalance(any(), any())).thenAnswer((_) async {});

      await service.confirmTransfer('exp-1', 'inc-1');

      verify(() => mockAccRepo.updateBalance('acc-1', -1000)).called(1);
      verify(() => mockAccRepo.updateBalance('acc-2', 1000)).called(1);
    });

    test('should throw if expense not found', () async {
      when(() => mockTxRepo.getById('exp-1')).thenAnswer((_) async => null);
      when(() => mockTxRepo.getById('inc-1')).thenAnswer((_) async => makeTx());

      expect(() => service.confirmTransfer('exp-1', 'inc-1'), throwsException);
    });
  });
}
