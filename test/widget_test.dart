
import 'package:flutter_test/flutter_test.dart';

import 'package:aozora_accounts/main.dart';

void main() {
  testWidgets('App structural smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const AozoraAccountsApp());

    // Verify that the title appears.
    expect(find.text('Aozora Accounts'), findsOneWidget);
  });
}
