import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../services/push_service.dart';
import '../services/reminder_service.dart';
import '../state/app_state.dart';

/// "18:00" for 1080 minutes after midnight.
String reminderLabel(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

/// Notifications: the daily reminder (with its time) and new messages.
Future<void> showReminderSheet(
  BuildContext context, {
  Future<bool> Function() askPermission = ReminderService.askPermission,
  Future<bool> Function() enablePush = PushService.enable,
  Future<void> Function() disablePush = PushService.disable,
}) {
  bool refused = false;
  bool busy = false;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setSheet) {
        final AppState state = AppScope.of(ctx);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text('Imenyesha',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(
                    "Telefoni izakwibutsa intego yawe. Iyo wamaze kuyuzuza, uwo munsi nta rwibutso uhabwa.",
                    style: TextStyle(color: AppColors.bodyText, height: 1.4)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Nyibutsa buri munsi',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  value: state.reminderOn,
                  onChanged: (bool on) async {
                    final bool allowed = !on || await askPermission();
                    if (!ctx.mounted) return;
                    setSheet(() => refused = !allowed);
                    if (allowed) state.setReminder(on: on);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: state.reminderOn,
                  leading: const Icon(Icons.schedule),
                  title: const Text('Isaha',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  trailing: Text(reminderLabel(state.reminderMinutes),
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: state.reminderOn
                              ? AppColors.primary
                              : AppColors.muted)),
                  onTap: () async {
                    final TimeOfDay? picked = await showTimePicker(
                      context: ctx,
                      initialTime: TimeOfDay(
                          hour: state.reminderMinutes ~/ 60,
                          minute: state.reminderMinutes % 60),
                      helpText: 'Hitamo isaha',
                      cancelText: 'Reka',
                      confirmText: 'Emeza',
                    );
                    if (picked != null) {
                      state.setReminder(
                          minutes: picked.hour * 60 + picked.minute);
                    }
                  },
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Ubutumwa bushya kuri telefoni',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      'Menya amakuru mashya ya Genda Neza, nubwo app ifunze.',
                      style: TextStyle(color: AppColors.muted)),
                  value: state.pushOn,
                  onChanged: busy
                      ? null
                      : (bool on) async {
                          setSheet(() => busy = true);
                          bool ok = true;
                          if (on) {
                            ok = await enablePush();
                          } else {
                            unawaited(disablePush());
                          }
                          if (!ctx.mounted) return;
                          setSheet(() {
                            busy = false;
                            refused = !ok;
                          });
                          if (ok) state.setPush(on);
                        },
                ),
                if (refused)
                  Text(
                      'Telefoni yanze notifications. Zemere muri Settings → Apps → Genda Neza → Notifications.',
                      style: TextStyle(color: AppColors.error, height: 1.4)),
              ],
            ),
          ),
        );
      },
    ),
  );
}
