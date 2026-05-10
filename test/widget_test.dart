import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/app/app.dart';

void main() {
  testWidgets('App should render', (WidgetTester tester) async {
    await tester.pumpWidget(const LedgerlyApp());
    expect(find.text('Ledgerly'), findsOneWidget);
  });
}
