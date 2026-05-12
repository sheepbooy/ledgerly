import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ledgerly/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('全链路端到端测试', () {
    testWidgets('完整用户流程: 启动 → 导航 → 记账 → 报表', (tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // ===== 1. 验证首页启动成功 =====
      expect(find.text('Ledgerly'), findsOneWidget);
      expect(find.text('今日概览'), findsOneWidget);
      expect(find.text('快捷操作'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);

      // ===== 2. 点击FAB打开快捷记账 =====
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('快捷记账'), findsWidgets);
      expect(find.text('输入记账内容'), findsOneWidget);

      // ===== 3. 输入并验证NLP解析 =====
      final textField = find.byType(TextField);
      await tester.enterText(textField, '午饭花了35块');
      await tester.pumpAndSettle();
      expect(find.text('智能解析结果'), findsOneWidget);
      expect(find.text('¥35.00'), findsWidgets);

      // ===== 4. 确认记账 =====
      await tester.tap(find.text('确认记账'));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // ===== 5. 回到首页，验证交易记录出现 =====
      // 底部弹窗应已关闭，回到首页
      expect(find.text('今日概览'), findsOneWidget);
      // 记账成功后，首页应显示今日支出
      expect(find.textContaining('¥35.00'), findsWidgets);

      // ===== 6. 导航到报表页 =====
      final reportNav = find.text('报表');
      await tester.tap(reportNav);
      await tester.pumpAndSettle(const Duration(seconds: 2));
      // 报表页可能显示loading或月份选择
      expect(find.byType(NavigationBar), findsOneWidget);

      // ===== 7. 导航到审核页 =====
      await tester.tap(find.text('审核'));
      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(find.byType(NavigationBar), findsOneWidget);

      // ===== 8. 导航到账户页 =====
      await tester.tap(find.text('账户'));
      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(find.byType(NavigationBar), findsOneWidget);

      // ===== 9. 回到首页 =====
      await tester.tap(find.text('首页'));
      await tester.pumpAndSettle();
      expect(find.text('今日概览'), findsOneWidget);
      expect(find.text('查看全部'), findsOneWidget);

      // ===== 10. 进入记录列表 =====
      await tester.tap(find.text('查看全部'));
      await tester.pumpAndSettle();
      expect(find.text('全部记录'), findsOneWidget);
    });
  });
}
