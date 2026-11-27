import 'package:amategeko_app/state/app_state.dart';
import 'package:amategeko_app/widgets/pinch_text_size.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('two fingers change the text size; one finger still scrolls and taps', (WidgetTester tester) async {
    final AppState state = AppState();
    final ScrollController scroll = ScrollController();
    int taps = 0;
    await tester.pumpWidget(MaterialApp(
      builder: (BuildContext context, Widget? child) => PinchTextSize(state: state, child: child!),
      home: Scaffold(
        body: ListView(controller: scroll, children: <Widget>[
          for (int i = 0; i < 40; i++) ListTile(title: Text('Umurongo $i'), onTap: () => taps++),
        ]),
      ),
    ));

    Future<void> pinch(double from, double to) async {
      const Offset c = Offset(400, 300);
      final TestGesture a = await tester.startGesture(c - Offset(from, 0));
      final TestGesture b = await tester.startGesture(c + Offset(from, 0));
      for (int i = 1; i <= 10; i++) {
        final double d = from + (to - from) * i / 10;
        await a.moveTo(c - Offset(d, 0));
        await b.moveTo(c + Offset(d, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await a.up();
      await b.up();
      await tester.pump(const Duration(seconds: 2));
    }

    await pinch(60, 80); // 1.33x: one step larger
    expect(state.textScale, 1.15);
    await pinch(40, 200); // far apart: stops at the largest
    expect(state.textScale, 1.3);
    await pinch(200, 40); // together: stops at the smallest
    expect(state.textScale, 0.9);
    expect(taps, 0);
    expect(scroll.offset, 0);

    await tester.tap(find.text('Umurongo 1'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(taps, 1);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(0));

    // While the full-screen picture is open, pinching leaves the text alone.
    PinchTextSize.paused++;
    await pinch(40, 200);
    expect(state.textScale, 0.9);
    PinchTextSize.paused--;
    expect(tester.takeException(), isNull);
  });
}
