import 'package:amategeko_app/state/app_state.dart';
import 'package:amategeko_app/widgets/text_size.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the Aa button changes the text size',
      (WidgetTester tester) async {
    final AppState state = AppState();
    await tester.pumpWidget(AppScope(
      notifier: state,
      child: const MaterialApp(home: Scaffold(body: TextSizeButton())),
    ));
    expect(state.textScale, 1.0);
    await tester.tap(find.text('Aa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nini cyane'));
    await tester.pumpAndSettle();
    expect(state.textScale, 1.3);
    expect(tester.takeException(), isNull);
  });
}
