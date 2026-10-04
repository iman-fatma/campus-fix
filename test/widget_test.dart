import 'package:flutter_test/flutter_test.dart';
import 'package:campus_fix/main.dart';

void main() {
  testWidgets('App splash screen smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const CampusFixApp());

    // Verify that CampusFix splash screen elements are rendered.
    expect(find.text('CampusFix'), findsOneWidget);
  });
}
