import 'package:flutter_test/flutter_test.dart';
import 'package:gesture_talk_app/main.dart';

void main() {
  testWidgets('Login screen appears', (WidgetTester tester) async {
    await tester.pumpWidget(const GestureTalkApp());
    await tester.pumpAndSettle();
    expect(find.text('GESTURE TALK'), findsOneWidget);
  });
}