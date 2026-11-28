import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../state/app_state.dart';

/// A red number on [child] when there are messages the learner has not opened.
class MessagesBadge extends StatelessWidget {
  const MessagesBadge({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    // Also rebuilt when new messages arrive from the server.
    return ValueListenableBuilder<int>(
      valueListenable: ContentRepository.instance.messagesVersion,
      builder: (BuildContext context, int _, Widget? __) {
        final int count =
            state.unreadMessages(ContentRepository.instance.notifications);
        return Badge(
          isLabelVisible: count > 0,
          label: Text(count > 9 ? '9+' : '$count'),
          child: child,
        );
      },
    );
  }
}
