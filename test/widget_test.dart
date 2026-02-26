import 'package:flutter_test/flutter_test.dart';
import 'package:book_tok/main.dart';

void main() {
  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const BookTokApp());

    // Verify that our app shows the empty state initially
    expect(find.text('No articles yet. Add one!'), findsOneWidget);
  });
}
