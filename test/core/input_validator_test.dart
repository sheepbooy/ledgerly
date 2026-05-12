import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/core/utils/input_validator.dart';

void main() {
  group('InputValidator - validateAmount', () {
    test('should accept valid amounts', () {
      expect(InputValidator.validateAmount('10.50'), isNull);
      expect(InputValidator.validateAmount('0.01'), isNull);
      expect(InputValidator.validateAmount('99999'), isNull);
    });

    test('should reject empty input', () {
      expect(InputValidator.validateAmount(null), isNotNull);
      expect(InputValidator.validateAmount(''), isNotNull);
      expect(InputValidator.validateAmount('  '), isNotNull);
    });

    test('should reject non-numeric input', () {
      expect(InputValidator.validateAmount('abc'), isNotNull);
      expect(InputValidator.validateAmount('12.3.4'), isNotNull);
    });

    test('should reject amounts below minimum', () {
      expect(InputValidator.validateAmount('0'), isNotNull);
      expect(InputValidator.validateAmount('0.001'), isNotNull);
    });

    test('should reject amounts above maximum', () {
      expect(InputValidator.validateAmount('100000000'), isNotNull);
    });

    test('should reject more than 2 decimal places', () {
      expect(InputValidator.validateAmount('10.555'), isNotNull);
      expect(InputValidator.validateAmount('10.55'), isNull);
    });
  });

  group('InputValidator - validateRequired', () {
    test('should accept non-empty strings', () {
      expect(InputValidator.validateRequired('hello'), isNull);
      expect(InputValidator.validateRequired('a'), isNull);
    });

    test('should reject empty strings', () {
      expect(InputValidator.validateRequired(null), isNotNull);
      expect(InputValidator.validateRequired(''), isNotNull);
      expect(InputValidator.validateRequired('   '), isNotNull);
    });

    test('should include field name in error', () {
      final result = InputValidator.validateRequired('', fieldName: '名称');
      expect(result, contains('名称'));
    });
  });

  group('InputValidator - validateMaxLength', () {
    test('should accept strings within limit', () {
      expect(InputValidator.validateMaxLength('hello', 10), isNull);
      expect(InputValidator.validateMaxLength(null, 10), isNull);
    });

    test('should reject strings exceeding limit', () {
      expect(InputValidator.validateMaxLength('hello world!', 5), isNotNull);
    });
  });

  group('InputValidator - validateDate', () {
    test('should accept valid dates', () {
      expect(InputValidator.validateDate('2024-06-15'), isNull);
      expect(InputValidator.validateDate('2020-01-01'), isNull);
    });

    test('should reject empty input', () {
      expect(InputValidator.validateDate(null), isNotNull);
      expect(InputValidator.validateDate(''), isNotNull);
    });

    test('should reject invalid date format', () {
      expect(InputValidator.validateDate('not-a-date'), isNotNull);
    });

    test('should reject dates before 2000', () {
      expect(InputValidator.validateDate('1999-12-31'), isNotNull);
    });

    test('should reject future dates', () {
      final future = DateTime.now().add(const Duration(days: 30));
      expect(InputValidator.validateDate(future.toIso8601String()), isNotNull);
    });
  });

  group('InputValidator - validateUuid', () {
    test('should accept valid UUIDs', () {
      expect(
        InputValidator.validateUuid('123e4567-e89b-12d3-a456-426614174000'),
        isNull,
      );
    });

    test('should reject empty input', () {
      expect(InputValidator.validateUuid(null), isNotNull);
      expect(InputValidator.validateUuid(''), isNotNull);
    });

    test('should reject invalid UUIDs', () {
      expect(InputValidator.validateUuid('not-a-uuid'), isNotNull);
      expect(InputValidator.validateUuid('12345'), isNotNull);
    });
  });

  group('InputValidator - domain-specific validators', () {
    test('validateCategoryName should enforce max 10 chars', () {
      expect(InputValidator.validateCategoryName('餐饮'), isNull);
      expect(InputValidator.validateCategoryName(''), isNotNull);
      expect(
        InputValidator.validateCategoryName('这是一个超级超级超级长的分类名称'),
        isNotNull,
      );
    });

    test('validateAccountName should enforce max 20 chars', () {
      expect(InputValidator.validateAccountName('支付宝'), isNull);
      expect(InputValidator.validateAccountName(''), isNotNull);
    });

    test('validateNote should enforce max 200 chars', () {
      expect(InputValidator.validateNote('正常备注'), isNull);
      expect(InputValidator.validateNote(null), isNull);
      expect(InputValidator.validateNote('x' * 201), isNotNull);
    });

    test('validateMerchant should enforce max 50 chars', () {
      expect(InputValidator.validateMerchant('星巴克'), isNull);
      expect(InputValidator.validateMerchant('x' * 51), isNotNull);
    });
  });
}
