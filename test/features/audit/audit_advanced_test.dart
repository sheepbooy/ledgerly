import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/features/audit/domain/engines/audit_engine.dart';
import 'package:ledgerly/features/core_data/domain/models/transaction.dart';

void main() {
  late AuditEngine engine;

  setUp(() {
    engine = AuditEngine();
  });

  Transaction _tx({
    required String id,
    double amount = 50,
    TransactionType type = TransactionType.expense,
    TransactionSource source = TransactionSource.manual,
    TransactionStatus status = TransactionStatus.confirmed,
    DateTime? createdAt,
    String accountId = 'acc1',
    String? merchant,
  }) {
    return Transaction(
      id: id,
      amount: amount,
      type: type,
      categoryId: 'cat1',
      accountId: accountId,
      source: source,
      status: status,
      merchant: merchant,
      createdAt: createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
      userId: 'user1',
    );
  }

  group('AuditEngine - detectMissing', () {
    test('should find notification records without manual match', () {
      final now = DateTime.now();
      final manual = [
        _tx(id: 'm1', amount: 50, createdAt: now),
      ];
      final notifications = [
        _tx(id: 'n1', amount: 50, createdAt: now), // matches m1
        _tx(id: 'n2', amount: 100, createdAt: now), // no match
      ];

      final missing = engine.detectMissing(
        manual: manual,
        fromNotifications: notifications,
      );

      expect(missing, hasLength(1));
      expect(missing.first.id, 'n2');
    });

    test('should return empty when all notifications have matches', () {
      final now = DateTime.now();
      final manual = [
        _tx(id: 'm1', amount: 50, createdAt: now),
        _tx(id: 'm2', amount: 100, createdAt: now),
      ];
      final notifications = [
        _tx(id: 'n1', amount: 50, createdAt: now),
        _tx(id: 'n2', amount: 100, createdAt: now),
      ];

      final missing = engine.detectMissing(
        manual: manual,
        fromNotifications: notifications,
      );

      expect(missing, isEmpty);
    });

    test('should not match if time difference > 24 hours', () {
      final now = DateTime.now();
      final manual = [
        _tx(id: 'm1', amount: 50, createdAt: now.subtract(const Duration(hours: 25))),
      ];
      final notifications = [
        _tx(id: 'n1', amount: 50, createdAt: now),
      ];

      final missing = engine.detectMissing(
        manual: manual,
        fromNotifications: notifications,
      );

      expect(missing, hasLength(1));
    });
  });

  group('AuditEngine - detectAnomalies', () {
    test('should detect abnormally large amounts', () {
      final now = DateTime(2026, 5, 12, 10, 0); // 10am normal time
      // Need enough normal data points to make outlier exceed 3σ
      final transactions = [
        _tx(id: '1', amount: 30, createdAt: now),
        _tx(id: '2', amount: 50, createdAt: now),
        _tx(id: '3', amount: 40, createdAt: now),
        _tx(id: '4', amount: 35, createdAt: now),
        _tx(id: '5', amount: 45, createdAt: now),
        _tx(id: '6', amount: 38, createdAt: now),
        _tx(id: '7', amount: 42, createdAt: now),
        _tx(id: '8', amount: 33, createdAt: now),
        _tx(id: '9', amount: 48, createdAt: now),
        _tx(id: '10', amount: 37, createdAt: now),
        _tx(id: 'outlier', amount: 5000, createdAt: now), // abnormally large (>10x median)
      ];

      final anomalies = engine.detectAnomalies(transactions);

      expect(anomalies.any((t) => t.id == 'outlier'), true);
    });

    test('should detect transactions at unusual hours (2-5am)', () {
      final normalTime = DateTime(2026, 5, 12, 14, 0); // 2pm
      final unusualTime = DateTime(2026, 5, 12, 3, 30); // 3:30am
      final transactions = [
        _tx(id: '1', amount: 50, createdAt: normalTime),
        _tx(id: '2', amount: 50, createdAt: normalTime),
        _tx(id: '3', amount: 50, createdAt: unusualTime), // unusual hour
      ];

      final anomalies = engine.detectAnomalies(transactions);

      expect(anomalies.any((t) => t.id == '3'), true);
    });

    test('should return empty for normal transactions', () {
      final now = DateTime(2026, 5, 12, 12, 0); // noon
      final transactions = [
        _tx(id: '1', amount: 30, createdAt: now),
        _tx(id: '2', amount: 50, createdAt: now),
        _tx(id: '3', amount: 40, createdAt: now),
      ];

      final anomalies = engine.detectAnomalies(transactions);

      expect(anomalies, isEmpty);
    });
  });

  group('AuditEngine - AuditHistoryEntry', () {
    test('should create history entry correctly', () {
      final entry = AuditHistoryEntry(
        transactionId: 'tx1',
        action: AuditAction.approve,
        reason: '手动确认',
        timestamp: DateTime(2026, 5, 12),
      );

      expect(entry.transactionId, 'tx1');
      expect(entry.action, AuditAction.approve);
      expect(entry.reason, '手动确认');
    });

    test('AuditAction enum has all expected values', () {
      expect(AuditAction.values, hasLength(5));
      expect(AuditAction.values, contains(AuditAction.approve));
      expect(AuditAction.values, contains(AuditAction.reject));
      expect(AuditAction.values, contains(AuditAction.merge));
      expect(AuditAction.values, contains(AuditAction.confirmTransfer));
      expect(AuditAction.values, contains(AuditAction.autoApprove));
    });
  });
}
