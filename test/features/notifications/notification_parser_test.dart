import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/features/notifications/data/notification_parser.dart';
import 'package:ledgerly/features/core_data/domain/models/transaction.dart';

void main() {
  late NotificationParser parser;

  setUp(() {
    parser = NotificationParser();
  });

  group('NotificationParser - Alipay', () {
    test('should parse alipay payment notification', () {
      final result = parser.parse(
        '你已成功付款35.50元',
        'com.eg.android.AlipayGphone',
      );

      expect(result.isValid, true);
      expect(result.amount, 35.50);
      expect(result.type, TransactionType.expense);
      expect(result.source, 'alipay');
    });

    test('should parse alipay transfer received', () {
      final result = parser.parse(
        '收到张三转账200元',
        'com.eg.android.AlipayGphone',
      );

      expect(result.isValid, true);
      expect(result.amount, 200.0);
      expect(result.type, TransactionType.income);
      expect(result.merchant, '张三');
    });

    test('should parse alipay payment with merchant', () {
      final result = parser.parse(
        '向星巴克付款42.00元',
        'com.eg.android.AlipayGphone',
      );

      expect(result.isValid, true);
      expect(result.amount, 42.0);
      expect(result.type, TransactionType.expense);
      expect(result.merchant, '星巴克');
    });

    test('should return invalid for non-payment notification', () {
      final result = parser.parse(
        '您的芝麻信用已更新',
        'com.eg.android.AlipayGphone',
      );

      expect(result.isValid, false);
    });
  });

  group('NotificationParser - WeChat', () {
    test('should parse wechat payment', () {
      final result = parser.parse(
        '微信支付消费18.50元',
        'com.tencent.mm',
      );

      expect(result.isValid, true);
      expect(result.amount, 18.50);
      expect(result.type, TransactionType.expense);
      expect(result.source, 'wechat');
    });

    test('should parse wechat receive', () {
      final result = parser.parse(
        '收款成功100.00元',
        'com.tencent.mm',
      );

      expect(result.isValid, true);
      expect(result.amount, 100.0);
      expect(result.type, TransactionType.income);
    });
  });

  group('NotificationParser - Bank', () {
    test('should parse bank expense', () {
      final result = parser.parse(
        '您的尾号1234账户支出人民币500.00',
        'com.icbc',
      );

      expect(result.isValid, true);
      expect(result.amount, 500.0);
      expect(result.type, TransactionType.expense);
      expect(result.source, 'bank');
    });

    test('should parse bank income', () {
      final result = parser.parse(
        '您的尾号5678账户收入8000.00元',
        'com.ccb.smartapp',
      );

      expect(result.isValid, true);
      expect(result.amount, 8000.0);
      expect(result.type, TransactionType.income);
    });

    test('should parse salary notification', () {
      final result = parser.parse(
        '您的账户收到工资15000.00元',
        'cmb.pb',
      );

      expect(result.isValid, true);
      expect(result.amount, 15000.0);
      expect(result.type, TransactionType.income);
    });
  });

  group('NotificationParser - Source identification', () {
    test('should identify alipay', () {
      final result = parser.parse('付款10元', 'com.eg.android.AlipayGphone');
      expect(result.source, 'alipay');
    });

    test('should identify wechat', () {
      final result = parser.parse('付款10元', 'com.tencent.mm');
      expect(result.source, 'wechat');
    });

    test('should identify bank apps', () {
      final result = parser.parse('支出10元', 'com.icbc');
      expect(result.source, 'bank');
    });

    test('should return package name for unknown source', () {
      final result = parser.parse('消费10元', 'com.unknown.app');
      expect(result.source, 'com.unknown.app');
    });
  });
}
