import 'package:flutter_test/flutter_test.dart';
import 'package:mahee/main.dart';

void main() {
  testWidgets('App smoke test builds FitLogApp without errors', (WidgetTester tester) async {
    await tester.pumpWidget(const FitLogApp());
    expect(find.byType(FitLogApp), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2000));
  });
}
