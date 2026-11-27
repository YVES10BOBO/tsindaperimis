import 'package:amategeko_app/screens/main_shell.dart';
import 'package:amategeko_app/state/app_state.dart';
import 'package:amategeko_app/widgets/road_nav_bar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('swiping changes the tab and the nav bar follows',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // The test font is much wider than the real one, so some cards report
    // overflow here only. This test is about moving between tabs.
    final FlutterExceptionHandler? report = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      if (details.exceptionAsString().contains('overflowed')) return;
      report?.call(details);
    };

    await tester.pumpWidget(AppScope(
      notifier: AppState(),
      child: const MaterialApp(home: MainShell()),
    ));
    await tester.pump(const Duration(seconds: 1));
    int current() =>
        tester.widget<RoadNavBar>(find.byType(RoadNavBar)).currentIndex;
    Future<void> settle() async {
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    final List<int> seen = <int>[current()];
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1500);
    await settle();
    seen.add(current());
    await tester.fling(find.byType(PageView), const Offset(400, 0), 1500);
    await settle();
    seen.add(current());

    // A far tab opens directly, and a neighbour slides.
    for (final String label in <String>['Ibindi', 'Iterambere']) {
      await tester.tap(find.descendant(
          of: find.byType(RoadNavBar), matching: find.text(label)));
      await settle();
      seen.add(current());
    }

    FlutterError.onError = report;
    expect(seen, <int>[0, 1, 0, 4, 3]);
    expect(tester.takeException(), isNull);
  });
}
