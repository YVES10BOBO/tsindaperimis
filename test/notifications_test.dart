import 'package:amategeko_app/data/models.dart';
import 'package:amategeko_app/services/reminder_service.dart';
import 'package:amategeko_app/state/app_state.dart';
import 'package:amategeko_app/widgets/reminder_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reminders start today only if the time is ahead and the goal is open',
      () {
    final DateTime now = DateTime(2026, 11, 30, 10, 0);
    final List<DateTime> open = reminderTimes(now, 18 * 60, false);
    expect(open.length, 14);
    expect(open.first, DateTime(2026, 11, 30, 18));
    // Days roll over into the next month.
    expect(open[1], DateTime(2026, 12, 1, 18));
    expect(reminderTimes(now, 18 * 60, true).first, DateTime(2026, 12, 1, 18));
    expect(reminderTimes(now, 9 * 60, false).first, DateTime(2026, 12, 1, 9));
  });

  test('opening the messages clears the unread number', () {
    final AppState state = AppState();
    const List<AppNotification> items = <AppNotification>[
      AppNotification(id: 'a', title: 'A', body: ''),
      AppNotification(id: 'b', title: 'B', body: ''),
    ];
    expect(state.unreadMessages(items), 2);
    state.markMessagesRead(items);
    expect(state.unreadMessages(items), 0);
    expect(
        state.unreadMessages(<AppNotification>[
          ...items,
          const AppNotification(id: 'c', title: 'C', body: ''),
        ]),
        1);
  });

  test('a deleted message is hidden, not counted, and can come back', () {
    final AppState state = AppState();
    const List<AppNotification> items = <AppNotification>[
      AppNotification(id: 'x', title: 'A', body: ''),
      AppNotification(id: 'y', title: 'B', body: ''),
    ];
    state.hideMessages(<String>['x']);
    expect(state.visibleMessages(items).map((AppNotification n) => n.id),
        <String>['y']);
    expect(state.unreadMessages(items), 1);
    state.restoreMessages(<String>['x']);
    expect(state.visibleMessages(items).length, 2);
  });

  testWidgets('the reminder turns on only when the phone allows it',
      (WidgetTester tester) async {
    final AppState state = AppState();
    bool allow = false;
    await tester.pumpWidget(AppScope(
      notifier: state,
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) => TextButton(
              onPressed: () => showReminderSheet(context,
                  askPermission: () async => allow,
                  enablePush: () async => allow,
                  disablePush: () async {}),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('18:00'), findsOneWidget);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(state.reminderOn, isFalse);
    expect(find.textContaining('Telefoni yanze'), findsOneWidget);

    allow = true;
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(state.reminderOn, isTrue);
    expect(find.textContaining('Telefoni yanze'), findsNothing);

    // New messages are a separate choice, off until turned on.
    expect(state.pushOn, isFalse);
    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();
    expect(state.pushOn, isTrue);
    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();
    expect(state.pushOn, isFalse);
  });
}
