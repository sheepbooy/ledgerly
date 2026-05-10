import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/features/recording/data/nlp/nlp_engine.dart';
import 'package:ledgerly/features/core_data/domain/models/transaction.dart';

void main() {
  group('NlpEngine', () {
    late NlpEngine engine;

    setUp(() {
      engine = NlpEngine();
    });

    group('extractAmount', () {
      test('should extract amount with 元 suffix', () {
        expect(engine.extractAmount('午饭花了35元'), 35.0);
      });

      test('should extract amount with 块 suffix', () {
        expect(engine.extractAmount('打车25块'), 25.0);
      });

      test('should extract amount with ¥ prefix', () {
        expect(engine.extractAmount('¥38.5'), 38.5);
      });

      test('should extract decimal amount', () {
        expect(engine.extractAmount('花了35.5元'), 35.5);
      });

      test('should return null for no amount', () {
        expect(engine.extractAmount('没有金额'), null);
      });
    });

    group('extractCategory', () {
      test('should extract 餐饮 category', () {
        expect(engine.extractCategory('午饭花了35'), '餐饮');
      });

      test('should extract 交通 category', () {
        expect(engine.extractCategory('打车25块'), '交通');
      });

      test('should extract 购物 category', () {
        expect(engine.extractCategory('淘宝买东西100元'), '购物');
      });

      test('should return null for unknown category', () {
        expect(engine.extractCategory('未知内容'), null);
      });
    });

    group('extractAccount', () {
      test('should extract 支付宝 account', () {
        expect(engine.extractAccount('支付宝付款35'), 'alipay');
      });

      test('should extract 微信 account', () {
        expect(engine.extractAccount('微信支付25'), 'wechat');
      });

      test('should return null for no account', () {
        expect(engine.extractAccount('付款35'), null);
      });
    });

    group('parse', () {
      test('should parse complete input', () {
        final result = engine.parse('午饭花了35块');
        expect(result.amount, 35.0);
        expect(result.categoryId, '餐饮');
        expect(result.type, TransactionType.expense);
        expect(result.confidence, greaterThan(0));
      });

      test('should parse income input', () {
        final result = engine.parse('工资收入8000');
        expect(result.amount, 8000.0);
        expect(result.type, TransactionType.income);
      });

      test('should parse input with account', () {
        final result = engine.parse('支付宝付款35');
        expect(result.amount, 35.0);
        expect(result.accountId, 'alipay');
      });

      test('should handle empty input', () {
        final result = engine.parse('');
        expect(result.amount, null);
      });
    });

    group('recommendCategory', () {
      test('should recommend categories based on keywords', () {
        final categories = engine.recommendCategory('星巴克咖啡');
        expect(categories, contains('餐饮'));
      });

      test('should return empty for unknown input', () {
        final categories = engine.recommendCategory('未知内容');
        expect(categories, isEmpty);
      });
    });
  });
}
