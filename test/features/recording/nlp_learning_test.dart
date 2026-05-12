import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/features/recording/data/nlp/nlp_engine.dart';

void main() {
  group('NlpEngine - User Preference Learning', () {
    test('should use user preferences over built-in keywords', () {
      final engine = NlpEngine(userPreferences: [
        const NlpPreference(keyword: '星巴克', categoryId: '咖啡', hitCount: 5),
      ]);

      final category = engine.extractCategory('星巴克拿铁38元');
      expect(category, '咖啡'); // Not '餐饮' from built-in
    });

    test('should fall back to built-in when no preference matches', () {
      final engine = NlpEngine(userPreferences: [
        const NlpPreference(keyword: '星巴克', categoryId: '咖啡', hitCount: 3),
      ]);

      final category = engine.extractCategory('午饭35块');
      expect(category, '餐饮'); // Built-in keyword match
    });

    test('should prefer higher hitCount preferences', () {
      final engine = NlpEngine(userPreferences: [
        const NlpPreference(keyword: '外卖', categoryId: '午餐', hitCount: 2),
        const NlpPreference(keyword: '外卖', categoryId: '晚餐', hitCount: 10),
      ]);

      final category = engine.extractCategory('外卖50元');
      expect(category, '晚餐'); // Higher hitCount wins
    });

    test('should work without any preferences (backwards compatible)', () {
      final engine = NlpEngine();
      final category = engine.extractCategory('打车25块');
      expect(category, '交通');
    });

    test('learnPreference should extract keyword from input', () {
      final engine = NlpEngine();
      final result = engine.learnPreference('星巴克 拿铁 38元', '咖啡');
      expect(result, isNotNull);
      expect(result!.$1, '星巴克');
      expect(result.$2, '咖啡');
    });

    test('learnPreference should return null for pure numbers', () {
      final engine = NlpEngine();
      final result = engine.learnPreference('38', '餐饮');
      expect(result, isNull);
    });
  });
}
