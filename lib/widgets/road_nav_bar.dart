import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';

class RoadNavItem {
  const RoadNavItem(this.label, this.icon, this.activeIcon);

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// Genda Neza's own bottom bar: the chosen icon sits in a round road sign that
/// rolls like a wheel along a dashed road, and a tap sends out a ring.
class RoadNavBar extends StatefulWidget {
  const RoadNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<RoadNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  State<RoadNavBar> createState() => _RoadNavBarState();
}

class _RoadNavBarState extends State<RoadNavBar> with TickerProviderStateMixin {
  static const double _height = 68;
  static const double _sign = 48;
  static const double _signTop = -14;

  late final AnimationController _move = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900), value: 1);
  late final AnimationController _ring = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 750), value: 1);

  /// Positions in "tab units": 0 is the first tab, 1 the second...
  late double _from = widget.currentIndex.toDouble();
  late double _to = _from;
  int _ringIndex = 0;

  double get _position =>
      lerpDouble(_from, _to, Curves.easeOutBack.transform(_move.value))!;

  @override
  void didUpdateWidget(RoadNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Also covers tabs opened from other screens (for example the home page).
    if (oldWidget.currentIndex != widget.currentIndex) {
      _from = _position;
      _to = widget.currentIndex.toDouble();
      if (MediaQuery.of(context).disableAnimations) {
        _move.value = 1;
      } else {
        _move.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _move.dispose();
    _ring.dispose();
    super.dispose();
  }

  void _tap(int i) {
    if (!MediaQuery.of(context).disableAnimations) {
      _ringIndex = i;
      _ring.forward(from: 0);
    }
    widget.onTap(i);
  }

  @override
  Widget build(BuildContext context) {
    final int count = widget.items.length;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: _height,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              final double slot = box.maxWidth / count;
              return AnimatedBuilder(
                animation: Listenable.merge(<Listenable>[_move, _ring]),
                builder: (BuildContext context, _) {
                  final double centre = slot * (_position + 0.5);
                  final double turn =
                      Curves.easeInOutCubic.transform(_move.value);
                  final double angle =
                      (_to >= _from ? 1 : -1) * 2 * math.pi * turn;
                  // The icon changes half way through the roll.
                  final int shown = _move.value < 0.5
                      ? _from.round().clamp(0, count - 1)
                      : widget.currentIndex;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _RoadPainter(
                            centre: centre,
                            road: AppColors.border,
                            ringCentre: slot * (_ringIndex + 0.5),
                            ring: _ring.value,
                            ringColor: AppColors.primary,
                          ),
                        ),
                      ),
                      Row(
                        children: <Widget>[
                          for (int i = 0; i < count; i++)
                            Expanded(child: _item(i)),
                        ],
                      ),
                      Positioned(
                        left: centre - _sign / 2,
                        top: _signTop,
                        child: IgnorePointer(
                          child: Transform.rotate(
                            angle: angle,
                            child: _RoadSignBadge(
                                size: _sign,
                                icon: widget.items[shown].activeIcon),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _item(int i) {
    final RoadNavItem item = widget.items[i];
    final bool selected = i == widget.currentIndex;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      onTap: () => _tap(i),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _tap(i),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 9, 2, 12),
          child: Column(
            children: <Widget>[
              // Hidden for the chosen tab: the rolling sign carries its icon.
              AnimatedOpacity(
                opacity: selected ? 0 : 1,
                duration: const Duration(milliseconds: 200),
                child: Icon(item.icon, size: 24, color: AppColors.muted),
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.2,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    color: selected ? AppColors.primary : AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A round blue road sign with a white rim, like the "mandatory" signs.
class _RoadSignBadge extends StatelessWidget {
  const _RoadSignBadge({required this.size, required this.icon});

  final double size;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        boxShadow: <BoxShadow>[
          BoxShadow(
              color: AppColors.primary.withAlpha(90),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color.lerp(AppColors.primary, Colors.white, 0.18)!,
              Color.lerp(AppColors.primary, Colors.black, 0.18)!,
            ],
          ),
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}

class _RoadPainter extends CustomPainter {
  _RoadPainter({
    required this.centre,
    required this.road,
    required this.ringCentre,
    required this.ring,
    required this.ringColor,
  });

  final double centre;
  final Color road;
  final double ringCentre;

  /// 0 when the finger touches, 1 when the ring has faded away.
  final double ring;
  final Color ringColor;

  static const Color _lane = Color(0xFFFFC83D);

  @override
  void paint(Canvas canvas, Size size) {
    final double y = size.height - 5;
    final Paint dash = Paint()
      ..color = road
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (double x = 6; x < size.width - 6; x += 18) {
      canvas.drawLine(Offset(x, y), Offset(x + 8, y), dash);
    }
    // The lit part of the road follows the sign.
    canvas.drawLine(
      Offset(centre - 16, y),
      Offset(centre + 16, y),
      Paint()
        ..color = _lane
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    if (ring < 1) {
      final double t = Curves.easeOut.transform(ring);
      canvas.drawCircle(
        Offset(ringCentre, 22),
        14 + 30 * t,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - t) + 0.5
          ..color = ringColor.withAlpha((150 * (1 - t)).round()),
      );
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.centre != centre ||
      old.ring != ring ||
      old.ringCentre != ringCentre ||
      old.road != road ||
      old.ringColor != ringColor;
}
