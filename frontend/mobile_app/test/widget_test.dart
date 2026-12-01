import 'package:flutter_test/flutter_test.dart';

import 'package:connect/main.dart';

void main() {
  testWidgets('App shows Connect', (WidgetTester tester) async {
    await tester.pumpWidget(const ConnectApp());

    expect(find.text('Connect'), findsOneWidget);
  });
}
