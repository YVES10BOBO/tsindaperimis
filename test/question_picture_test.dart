import 'package:amategeko_app/widgets/question_picture.dart';
import 'package:amategeko_app/widgets/road_sign.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a photo uses the card width and opens full screen', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: EdgeInsets.all(20),
          child: Column(children: <Widget>[
            QuestionPicture(
                imagePath: 'assets/images/road_signs/pdf/pdf-sign-21-01.jpeg',
                signSize: 120),
          ]),
        ),
      ),
    ));
    final Size shown = tester.getSize(find.byType(RoadSignVisual));
    expect(shown.width, 320);
    expect(shown.height, 190);

    await tester.tap(find.byType(QuestionPicture));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
  });
}
