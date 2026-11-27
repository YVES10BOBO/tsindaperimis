import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_state.dart';
import 'text_size.dart';

/// Spreading two fingers anywhere makes the text one size larger, pinching them
/// makes it smaller (the same sizes as the "Aa" button).
class PinchTextSize extends StatefulWidget {
  const PinchTextSize({super.key, required this.state, required this.child});

  final AppState state;
  final Widget child;

  /// Above 0 while a screen uses two fingers itself (the full-screen picture).
  static int paused = 0;

  /// How far the fingers must spread (or close) for one size step.
  static const double step = 1.22;

  @override
  State<PinchTextSize> createState() => _PinchTextSizeState();
}

class _PinchTextSizeState extends State<PinchTextSize> {
  int _startIndex = 0;
  String? _shown;
  Timer? _hide;

  int get _currentIndex {
    final int i = textSizes
        .indexWhere(((String, double) s) => s.$2 == widget.state.textScale);
    return i < 0 ? 1 : i;
  }

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  void _onStart() => _startIndex = _currentIndex;

  void _onUpdate(double ratio) {
    int steps = 0;
    double r = ratio;
    while (r >= PinchTextSize.step) {
      r /= PinchTextSize.step;
      steps++;
    }
    while (r > 0 && r <= 1 / PinchTextSize.step) {
      r *= PinchTextSize.step;
      steps--;
    }
    final int index = (_startIndex + steps).clamp(0, textSizes.length - 1);
    if (index == _currentIndex) return;
    final (String label, double scale) = textSizes[index];
    HapticFeedback.selectionClick();
    widget.state.setTextScale(scale);
    setState(() => _shown = label);
    _hide?.cancel();
    _hide = Timer(const Duration(milliseconds: 1100), () {
      if (mounted) setState(() => _shown = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return RawGestureDetector(
      behavior: HitTestBehavior.translucent,
      gestures: <Type, GestureRecognizerFactory>{
        _PinchRecognizer:
            GestureRecognizerFactoryWithHandlers<_PinchRecognizer>(
          () => _PinchRecognizer(),
          (_PinchRecognizer r) => r
            ..onStart = _onStart
            ..onUpdate = _onUpdate,
        ),
      },
      child: Stack(
        children: <Widget>[
          widget.child,
          if (_shown != null)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xE6111827),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text('Aa  $_shown',
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            decoration: TextDecoration.none)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Reports how far two fingers have moved apart. As soon as the second finger
/// lands it takes over, so a pinch does not also scroll, swipe or tap.
class _PinchRecognizer extends OneSequenceGestureRecognizer {
  VoidCallback? onStart;
  ValueChanged<double>? onUpdate;

  final Map<int, Offset> _fingers = <int, Offset>{};
  double? _startDistance;

  double get _distance {
    final List<Offset> p = _fingers.values.toList();
    return (p[0] - p[1]).distance;
  }

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      PinchTextSize.paused == 0 && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _fingers[event.pointer] = event.position;
    if (_fingers.length == 2) {
      _startDistance = _distance;
      onStart?.call();
      resolve(GestureDisposition.accepted);
    }
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent && _fingers.containsKey(event.pointer)) {
      _fingers[event.pointer] = event.position;
      final double? start = _startDistance;
      if (_fingers.length == 2 && start != null && start > 0) {
        onUpdate?.call(_distance / start);
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      // A single finger was never a pinch: leave it to the screen.
      if (_startDistance == null) {
        resolvePointer(event.pointer, GestureDisposition.rejected);
      }
      _fingers.remove(event.pointer);
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _fingers.clear();
    _startDistance = null;
  }

  @override
  String get debugDescription => 'pinch for text size';
}
