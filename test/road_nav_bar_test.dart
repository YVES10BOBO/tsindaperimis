import 'package:amategeko_app/widgets/road_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('tapping a link selects it and shows its active icon',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    int index = 0;
    await tester.pumpWidget(MaterialApp(
      home: StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) => Scaffold(
          bottomNavigationBar: RoadNavBar(
            currentIndex: index,
            onTap: (int i) => setState(() => index = i),
            items: const <RoadNavItem>[
              RoadNavItem('Ahabanza', Icons.home_outlined, Icons.home),
              RoadNavItem(
                  'Imyitozo', Icons.edit_note_outlined, Icons.edit_note),
              RoadNavItem(
                  'Ikizamini', Icons.assignment_outlined, Icons.assignment),
              RoadNavItem(
                  'Iterambere', Icons.insights_outlined, Icons.insights),
              RoadNavItem('Ibindi', Icons.menu, Icons.menu_open),
            ],
          ),
        ),
      ),
    ));
    expect(find.byIcon(Icons.home), findsOneWidget);
    for (final (int i, String label, IconData icon)
        in <(int, String, IconData)>[
      (3, 'Iterambere', Icons.insights),
      (4, 'Ibindi', Icons.menu_open),
      (1, 'Imyitozo', Icons.edit_note),
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(index, i);
      expect(find.byIcon(icon), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
