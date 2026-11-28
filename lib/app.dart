import 'dart:async';

import 'package:flutter/material.dart';

import 'core/app_colors.dart';
import 'core/app_info.dart';
import 'core/app_theme.dart';
import 'data/content_repository.dart';
import 'screens/main_shell.dart';
import 'screens/welcome_screen.dart';
import 'services/push_service.dart';
import 'services/reminder_service.dart';
import 'state/app_state.dart';
import 'widgets/pinch_text_size.dart';

class AmategekoApp extends StatefulWidget {
  const AmategekoApp({super.key});

  @override
  State<AmategekoApp> createState() => _AmategekoAppState();
}

class _AmategekoAppState extends State<AmategekoApp>
    with WidgetsBindingObserver {
  final AppState _state = AppState();

  // Chosen once at launch: a learner whose login is saved goes straight in.
  late final Widget _firstScreen =
      _state.isGuest ? const WelcomeScreen() : const MainShell();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(ReminderService.createChannels());
    // Opening the app plans the next days' reminders.
    if (_state.reminderOn) _state.syncReminder();
    if (_state.pushOn) unawaited(PushService.start());
  }

  // Back in the app: look for new messages and plan the reminders again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    unawaited(ContentRepository.instance.refreshNotifications());
    if (_state.reminderOn) _state.syncReminder();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _state.dispose();
    super.dispose();
  }

  // Telefoni ihinduye Light/Dark (iyo umukoresha yahisemo "Bijyane na telefoni")
  @override
  void didChangePlatformBrightness() {
    if (_state.themeMode == ThemeMode.system) setState(() {});
  }

  bool _isDark() {
    switch (_state.themeMode) {
      case ThemeMode.dark:
        return true;
      case ThemeMode.light:
        return false;
      case ThemeMode.system:
        return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _state,
      builder: (BuildContext context, Widget? _) {
        final bool dark = _isDark();
        AppColors.isDark = dark;
        return AppScope(
          notifier: _state,
          child: MaterialApp(
            title: AppInfo.name,
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(dark: dark),
            // The learner's text size, on top of the phone's own setting.
            builder: (BuildContext context, Widget? child) {
              final MediaQueryData media = MediaQuery.of(context);
              final double chosen = _state.textScale;
              return MediaQuery(
                data: chosen == 1.0
                    ? media
                    : media.copyWith(
                        textScaler: TextScaler.linear(
                            (media.textScaler.scale(14) / 14 * chosen)
                                .clamp(0.8, 1.6))),
                // Two fingers also change the text size.
                child: PinchTextSize(state: _state, child: child!),
              );
            },
            home: _firstScreen,
          ),
        );
      },
    );
  }
}
