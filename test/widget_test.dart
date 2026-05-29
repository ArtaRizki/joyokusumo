import 'package:flutter_test/flutter_test.dart';
import 'package:joyokusumo/main.dart';

void main() {
  testWidgets('Joyokusumo App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const JoyokusumoApp());

    // Verify that our login screen is shown.
    expect(find.text('JOYOKUSUMO'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}
