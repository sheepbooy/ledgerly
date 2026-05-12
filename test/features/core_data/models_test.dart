import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/features/core_data/domain/models/transaction.dart';
import 'package:ledgerly/features/core_data/domain/models/account.dart';
import 'package:ledgerly/features/core_data/domain/models/category.dart';
import 'package:ledgerly/features/core_data/domain/models/budget.dart';

void main() {
  group('Transaction Model', () {
    final now = DateTime(2024, 1, 15, 10, 30);
    final transaction = Transaction(
      id: 'tx-001',
      amount: 35.5,
      type: TransactionType.expense,
      categoryId: 'cat-food',
      accountId: 'acc-alipay',
      toAccountId: null,
      merchant: '美团',
      note: '午饭',
      tags: ['餐饮', '外卖'],
      source: TransactionSource.nlp,
      status: TransactionStatus.confirmed,
      createdAt: now,
      updatedAt: now,
      userId: 'user1',
    );

    test('toJson should serialize all fields', () {
      final json = transaction.toJson();
      expect(json['id'], 'tx-001');
      expect(json['amount'], 35.5);
      expect(json['type'], 'expense');
      expect(json['category_id'], 'cat-food');
      expect(json['account_id'], 'acc-alipay');
      expect(json['merchant'], '美团');
      expect(json['note'], '午饭');
      expect(json['tags'], ['餐饮', '外卖']);
      expect(json['source'], 'nlp');
      expect(json['status'], 'confirmed');
      expect(json['user_id'], 'user1');
    });

    test('fromJson should deserialize correctly', () {
      final json = transaction.toJson();
      final restored = Transaction.fromJson(json);
      expect(restored.id, transaction.id);
      expect(restored.amount, transaction.amount);
      expect(restored.type, transaction.type);
      expect(restored.categoryId, transaction.categoryId);
      expect(restored.accountId, transaction.accountId);
      expect(restored.merchant, transaction.merchant);
      expect(restored.source, transaction.source);
      expect(restored.status, transaction.status);
    });

    test('toJson/fromJson roundtrip with location', () {
      final withLocation = transaction.copyWith(
        location: const Location(latitude: 39.9, longitude: 116.4, address: '北京'),
      );
      final json = withLocation.toJson();
      final restored = Transaction.fromJson(json);
      expect(restored.location, isNotNull);
      expect(restored.location!.latitude, 39.9);
      expect(restored.location!.address, '北京');
    });

    test('toJson/fromJson roundtrip with transfer', () {
      final transfer = transaction.copyWith(
        type: TransactionType.transfer,
        toAccountId: 'acc-wechat',
      );
      final json = transfer.toJson();
      final restored = Transaction.fromJson(json);
      expect(restored.type, TransactionType.transfer);
      expect(restored.toAccountId, 'acc-wechat');
    });

    test('copyWith should update specified fields', () {
      final updated = transaction.copyWith(amount: 50, merchant: '饿了么');
      expect(updated.amount, 50);
      expect(updated.merchant, '饿了么');
      expect(updated.id, transaction.id); // unchanged
      expect(updated.type, transaction.type); // unchanged
    });

    test('copyWith with no args should return equivalent object', () {
      final copy = transaction.copyWith();
      expect(copy.id, transaction.id);
      expect(copy.amount, transaction.amount);
      expect(copy.merchant, transaction.merchant);
    });
  });

  group('Account Model', () {
    final now = DateTime(2024, 1, 1);
    final account = Account(
      id: 'acc-001',
      name: '支付宝',
      type: AccountType.alipay,
      balance: 1000.0,
      userId: 'user1',
      createdAt: now,
      updatedAt: now,
    );

    test('toJson should serialize all fields', () {
      final json = account.toJson();
      expect(json['id'], 'acc-001');
      expect(json['name'], '支付宝');
      expect(json['type'], 'alipay');
      expect(json['balance'], 1000.0);
      expect(json['currency'], 'CNY');
      expect(json['is_default'], false);
      expect(json['is_archived'], false);
    });

    test('fromJson should deserialize correctly', () {
      final json = account.toJson();
      final restored = Account.fromJson(json);
      expect(restored.id, account.id);
      expect(restored.name, account.name);
      expect(restored.type, account.type);
      expect(restored.balance, account.balance);
    });

    test('toJson/fromJson roundtrip with credit card fields', () {
      final creditCard = account.copyWith(
        type: AccountType.credit,
        creditLimit: 50000,
        billingDay: 15,
      );
      final json = creditCard.toJson();
      final restored = Account.fromJson(json);
      expect(restored.type, AccountType.credit);
      expect(restored.creditLimit, 50000);
      expect(restored.billingDay, 15);
    });

    test('copyWith should update specified fields', () {
      final updated = account.copyWith(balance: 2000, name: '支付宝余额');
      expect(updated.balance, 2000);
      expect(updated.name, '支付宝余额');
      expect(updated.id, account.id);
    });

    test('all AccountType values should be serializable', () {
      for (final type in AccountType.values) {
        final acc = account.copyWith(type: type);
        final json = acc.toJson();
        final restored = Account.fromJson(json);
        expect(restored.type, type);
      }
    });
  });

  group('Category Model', () {
    final category = Category(
      id: 'cat-food',
      name: '餐饮',
      icon: '🍜',
      color: '#FF5722',
      type: TransactionType.expense,
      isDefault: true,
      sortOrder: 1,
    );

    test('toJson should serialize all fields', () {
      final json = category.toJson();
      expect(json['id'], 'cat-food');
      expect(json['name'], '餐饮');
      expect(json['icon'], '🍜');
      expect(json['type'], 'expense');
      expect(json['is_default'], true);
      expect(json['sort_order'], 1);
    });

    test('fromJson should deserialize correctly', () {
      final json = category.toJson();
      final restored = Category.fromJson(json);
      expect(restored.id, category.id);
      expect(restored.name, category.name);
      expect(restored.type, category.type);
      expect(restored.isDefault, true);
    });

    test('toJson/fromJson with parent category', () {
      final sub = category.copyWith(parentId: 'cat-parent');
      final json = sub.toJson();
      final restored = Category.fromJson(json);
      expect(restored.parentId, 'cat-parent');
    });

    test('fromJson with defaults for optional fields', () {
      final json = {'id': 'c1', 'name': '测试', 'type': 'income'};
      final cat = Category.fromJson(json);
      expect(cat.icon, '📦');
      expect(cat.color, '#9E9E9E');
      expect(cat.isDefault, false);
      expect(cat.sortOrder, 0);
    });
  });

  group('Budget Model', () {
    final now = DateTime(2024, 1, 1);
    final budget = Budget(
      id: 'budget-001',
      month: '2024-01',
      categoryId: 'cat-food',
      amount: 2000,
      userId: 'user1',
      createdAt: now,
      updatedAt: now,
    );

    test('toJson should serialize all fields', () {
      final json = budget.toJson();
      expect(json['id'], 'budget-001');
      expect(json['month'], '2024-01');
      expect(json['category_id'], 'cat-food');
      expect(json['amount'], 2000);
      expect(json['user_id'], 'user1');
    });

    test('fromJson should deserialize correctly', () {
      final json = budget.toJson();
      final restored = Budget.fromJson(json);
      expect(restored.id, budget.id);
      expect(restored.month, budget.month);
      expect(restored.categoryId, budget.categoryId);
      expect(restored.amount, budget.amount);
    });

    test('toJson/fromJson with null categoryId (total budget)', () {
      final totalBudget = Budget(
        id: 'budget-002', month: '2024-01', categoryId: null,
        amount: 5000, userId: 'user1',
        createdAt: DateTime(2024, 1, 1), updatedAt: DateTime(2024, 1, 1),
      );
      final json = totalBudget.toJson();
      expect(json['category_id'], isNull);
      final restored = Budget.fromJson(json);
      expect(restored.categoryId, isNull);
    });

    test('copyWith should update specified fields', () {
      final updated = budget.copyWith(amount: 3000);
      expect(updated.amount, 3000);
      expect(updated.id, budget.id);
    });
  });

  group('Location Model', () {
    test('toJson/fromJson roundtrip', () {
      const location = Location(latitude: 31.23, longitude: 121.47, address: '上海');
      final json = location.toJson();
      final restored = Location.fromJson(json);
      expect(restored.latitude, 31.23);
      expect(restored.longitude, 121.47);
      expect(restored.address, '上海');
    });

    test('toJson/fromJson without address', () {
      const location = Location(latitude: 31.23, longitude: 121.47);
      final json = location.toJson();
      expect(json['address'], isNull);
      final restored = Location.fromJson(json);
      expect(restored.address, isNull);
    });
  });
}
