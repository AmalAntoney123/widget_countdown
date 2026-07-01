import 'package:flutter_test/flutter_test.dart';
import 'package:nothing_countdown_widget/main.dart';

void main() {
  testWidgets('Nothing Countdown App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const NothingCountdownApp());

    // Verify that our app starts and shows the title.
    expect(find.text('NOTHING'), findsWidgets);
  });
}
