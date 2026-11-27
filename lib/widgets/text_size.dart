import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../state/app_state.dart';

/// The text sizes a learner can choose, smallest first.
const List<(String, double)> textSizes = <(String, double)>[
  ('Ntoya', 0.9),
  ('Isanzwe', 1.0),
  ('Nini', 1.15),
  ('Nini cyane', 1.3),
];

/// The "Aa" button: opens the text size choices.
class TextSizeButton extends StatelessWidget {
  const TextSizeButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: "Ingano y'inyandiko",
      // Keeps its size, so it always fits next to the other buttons.
      icon: Text('Aa',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.text)),
      onPressed: () => showTextSizeSheet(context),
    );
  }
}

/// The new size applies to the whole app at once and is remembered.
Future<void> showTextSizeSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext ctx) {
      final AppState state = AppScope.of(ctx);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text("Ingano y'inyandiko",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Urugero: Iki cyapa gisobanura iki?',
                  style: TextStyle(fontSize: 16, color: AppColors.bodyText)),
              const SizedBox(height: 8),
              for (final (String label, double scale) in textSizes)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  selected: state.textScale == scale,
                  title: Text(label,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  trailing: Icon(
                      state.textScale == scale
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: state.textScale == scale
                          ? AppColors.primary
                          : AppColors.muted),
                  onTap: () => state.setTextScale(scale),
                ),
            ],
          ),
        ),
      );
    },
  );
}
