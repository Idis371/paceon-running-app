import 'package:flutter_test/flutter_test.dart';
import 'package:paceon_running_app/main.dart';

void main() {
  testWidgets('PACEON app smoke test', (tester) async {
    await tester.pumpWidget(const PaceonApp());
    expect(find.text('PACEON'), findsOneWidget);
  });
}
