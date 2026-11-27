import 'package:amategeko_app/core/auth_messages.dart';
import 'package:amategeko_app/core/email_typo.dart';
import 'package:amategeko_app/screens/auth_screen.dart';
import 'package:amategeko_app/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('Supabase errors are shown in Kinyarwanda', () {
    expect(authMessage(const AuthException('Invalid login credentials', code: 'invalid_credentials')), kWrongLoginMessage);
    expect(authMessage(const AuthException('Invalid login credentials')), kWrongLoginMessage);
    expect(authMessage(const AuthException('User already registered', code: 'user_already_exists')), kEmailTakenMessage);
    expect(authMessage(const AuthException('email rate limit exceeded', code: 'over_email_send_rate_limit')), startsWith('Wagerageje kenshi'));
    expect(authMessage(const AuthException('Email not confirmed', code: 'email_not_confirmed')), startsWith('Banza wemeze'));
    expect(authMessage(AuthRetryableFetchException(message: 'SocketException')), kNoInternetMessage);
    // Anything unknown is still never shown in English.
    expect(authMessage(const AuthException('Something odd happened')), 'Ntibyakunze. Ongera ugerageze.');
  });

  test('only known misspellings get a suggestion', () {
    expect(suggestEmail('yves@gmial.com'), 'yves@gmail.com');
    expect(suggestEmail(' Yves@Gmail.Con '), 'yves@gmail.com');
    for (final String fine in <String>[
      'yves@gmail.com', 'a@santech.rw', 'a@somedomainname.com', 'a@mail.com',
      'a@ymail.com', 'a@yahoo.co.uk', 'a@ur.ac.rw', 'yves', '@gmial.com',
    ]) {
      expect(suggestEmail(fine), isNull, reason: fine);
    }
  });

  Future<void> open(WidgetTester tester, {required bool register}) async {
    tester.view.physicalSize = const Size(600, 1300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AppScope(
      notifier: AppState(),
      child: MaterialApp(home: AuthScreen(isRegister: register)),
    ));
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('new accounts need a strong password', (WidgetTester tester) async {
    await open(tester, register: true);
    await tester.enterText(find.byType(TextFormField).at(0), 'Yves');
    await tester.enterText(find.byType(TextFormField).at(1), 'a@b.com');
    await tester.enterText(find.byType(TextFormField).at(2), '123456');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Iyandikishe'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Iyandikishe'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Nibura inyuguti 8'), findsOneWidget);
    expect(find.text('Komeza utiyandikishije'), findsNothing);
  });

  testWidgets('a misspelled address can be corrected with one tap', (WidgetTester tester) async {
    await open(tester, register: true);
    await tester.enterText(find.byType(TextFormField).at(1), 'yves@gmial.com');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Wari ushatse kwandika yves@gmail.com?'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('yves@gmail.com'), findsOneWidget);
    expect(find.textContaining('Wari ushatse'), findsNothing);
  });

  testWidgets('sign-in accepts an old short password and offers guest access', (WidgetTester tester) async {
    await open(tester, register: false);
    final Finder guest = find.text('Komeza utiyandikishije');
    expect(guest, findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), '123456');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Injira'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Injira'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Nibura inyuguti 8'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
