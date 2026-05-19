import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutrisense_ai/main.dart';

void main() {
  testWidgets('NutriSense App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ProviderScope(child: NutriSenseApp()));

    // Basic check to see if the app starts
    expect(find.byType(NutriSenseApp), findsOneWidget);
  });
}
