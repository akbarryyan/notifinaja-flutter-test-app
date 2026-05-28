import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_test_app/main.dart';

void main() {
  testWidgets('renders Notifinaja demo screen', (WidgetTester tester) async {
    await tester.pumpWidget(
      const NotifinajaTestApp(bootstrapResult: FirebaseBootstrapResult()),
    );
    await tester.pump();

    expect(find.text('Notifinaja Test App'), findsOneWidget);
    expect(find.text('Register Device via FCM + SDK'), findsOneWidget);
  });
}
