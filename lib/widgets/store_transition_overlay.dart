import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// The store switch, poured: the next store's colour rises from the bottom
/// like tea filling a glass (or cream, for the bakery), its surface a moving
/// wave with bubbles (the café) or sprinkles (the bakery) rising through it.
/// When it's full, the store's wordmark settles in; the store swaps behind it
/// ([onTransitionPoint], while the screen is covered); then it drains away,
/// revealing the store from the top down.
///
/// With reduced motion on, it is a short fade instead.
class StoreTransitionOverlay extends StatefulWidget {
  final Color color;
  final String logoAsset;
  final VoidCallback onTransitionPoint;
  final VoidCallback onComplete;

  /// Where the tapped store sits on screen: the first bubbles rise below it.
  final Alignment originAlignment;

  const StoreTransitionOverlay({
    super.key,
    required this.color,
    required this.logoAsset,
    required this.onTransitionPoint,
    required this.onComplete,
    this.originAlignment = const Alignment(0, -0.75),
  });

  static void show(
    BuildContext context, {
    required Color color,
    required String logoAsset,
    required VoidCallback onTransitionPoint,
    Alignment originAlignment = const Alignment(0, -0.75),
  }) {
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => StoreTransitionOverlay(
        color: color,
        logoAsset: logoAsset,
        onTransitionPoint: onTransitionPoint,
        originAlignment: originAlignment,
        onComplete: () => entry.remove(),
      ),
    );
    Overlay.of(context).insert(entry);
  }

  @override
  State<StoreTransitionOverlay> createState() => _StoreTransitionOverlayState();
}

class _StoreTransitionOverlayState extends State<StoreTransitionOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Fleck> _flecks;
  bool _swapped = false;
  bool _calm = false;

  // The timeline, as fractions of the whole.
  static const _filled = 0.40; // the colour reaches the top
  static const _swapAt = 0.52; // the store changes behind the wordmark
  static const _drainFrom = 0.64; // it starts draining away

  @override
  void initState() {
    super.initState();
    final random = math.Random();
    final from = (widget.originAlignment.x + 1) / 2;
    _flecks = List.generate(22, (i) {
      // The first few rise right below the tapped store; the rest anywhere.
      final x = i < 6
          ? (from + (random.nextDouble() - 0.5) * 0.25)
          : random.nextDouble();
      return _Fleck(
        x: x.clamp(0.04, 0.96),
        size: 3 + random.nextDouble() * 7,
        delay: random.nextDouble() * 0.35,
        sway: (random.nextDouble() - 0.5) * 0.06,
        spin: random.nextDouble() * math.pi,
        hue: random.nextInt(_sprinkles.length),
      );
    });
    _controller =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1500),
        )..addListener(() {
          if (_controller.value >= _swapAt && !_swapped) {
            _swapped = true;
            widget.onTransitionPoint();
          }
        });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    _calm = MediaQuery.of(context).disableAnimations;
    if (_calm) _controller.duration = const Duration(milliseconds: 450);
    _controller.forward().then((_) => widget.onComplete());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// How much of the screen the colour covers, from the bottom (0 to 1), and
  /// where its surface is once it drains (the surface then moves down).
  ({double level, bool draining}) _liquid(double t) {
    if (t < _filled) {
      return (
        level: Curves.easeInOutCubic.transform(t / _filled),
        draining: false,
      );
    }
    if (t < _drainFrom) return (level: 1, draining: false);
    return (
      level:
          1 - Curves.easeInCubic.transform((t - _drainFrom) / (1 - _drainFrom)),
      draining: true,
    );
  }

  double _logo(double t) {
    if (t < _filled - 0.04) return 0;
    if (t < _filled + 0.08) return (t - (_filled - 0.04)) / 0.12;
    if (t < _drainFrom - 0.02) return 1;
    if (t < _drainFrom + 0.08) return 1 - (t - (_drainFrom - 0.02)) / 0.10;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final bakery = widget.logoAsset.contains('cream');
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          if (_calm) {
            final o = t < 0.5 ? t * 2 : 2 - t * 2;
            return Opacity(
              opacity: o.clamp(0.0, 1.0),
              child: ColoredBox(color: widget.color),
            );
          }
          final liquid = _liquid(t);
          final logo = _logo(t).clamp(0.0, 1.0);
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _PourPainter(
                  color: widget.color,
                  level: liquid.level,
                  draining: liquid.draining,
                  phase: t * math.pi * 7,
                  flecks: _flecks,
                  bakery: bakery,
                  time: t,
                ),
              ),
              Center(
                child: Opacity(
                  opacity: logo,
                  child: Transform.translate(
                    offset: Offset(
                      0,
                      18 * (1 - Curves.easeOutBack.transform(logo)),
                    ),
                    child: Transform.scale(
                      scale: 0.92 + 0.08 * Curves.easeOutBack.transform(logo),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 26.w,
                          vertical: 22.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(28.r),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 30,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          widget.logoAsset,
                          // Wide enough for the Cream N Crust wordmark; the
                          // squarer Teas N Trees mark centres inside it.
                          width: 220.w,
                          height: 84.h,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A bubble (café) or a sprinkle (bakery) rising through the colour.
class _Fleck {
  final double x, size, delay, sway, spin;
  final int hue;
  const _Fleck({
    required this.x,
    required this.size,
    required this.delay,
    required this.sway,
    required this.spin,
    required this.hue,
  });
}

const _sprinkles = [
  Color(0xFFFFF3E0),
  Color(0xFFF8BBD0),
  Color(0xFFFFE082),
  Color(0xFFB3E5FC),
  Colors.white,
];

class _PourPainter extends CustomPainter {
  final Color color;
  final double level, phase, time;
  final bool draining, bakery;
  final List<_Fleck> flecks;

  _PourPainter({
    required this.color,
    required this.level,
    required this.draining,
    required this.phase,
    required this.flecks,
    required this.bakery,
    required this.time,
  });

  /// The colour's body: everything below a wavy surface. Filling, the surface
  /// rises from the bottom; draining, the body falls away and the surface is its top.
  Path _body(Size size, double amplitude, double shift) {
    final top = size.height * (1 - (draining ? 1 : level));
    final drop = draining ? size.height * (1 - level) : 0.0;
    final path = Path()..moveTo(0, size.height + drop);
    for (double x = 0; x <= size.width; x += 6) {
      final wave =
          math.sin(x / size.width * math.pi * 2.2 + phase + shift) * amplitude +
          math.sin(x / size.width * math.pi * 4.6 - phase * 0.7 + shift) *
              amplitude *
              0.35;
      path.lineTo(x, top + drop + wave);
    }
    return path
      ..lineTo(size.width, size.height + drop)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (level <= 0) return;
    // Waves calm as the colour fills the screen, and stir again as it drains.
    final calm = draining ? 1.0 : (1 - level).clamp(0.0, 1.0) * 1.4 + 0.15;
    final amplitude = (size.height * 0.022) * calm.clamp(0.15, 1.0);

    // A lighter layer just ahead of the main one: the surface catching light.
    canvas.drawPath(
      _body(size, amplitude * 1.15, 1.2).shift(Offset(0, -amplitude * 1.2)),
      Paint()..color = Color.lerp(color, Colors.white, 0.35)!,
    );
    final body = _body(size, amplitude, 0);
    canvas.drawPath(body, Paint()..color = color);

    // Bubbles or sprinkles, only inside the colour, rising faster than it.
    canvas.save();
    canvas.clipPath(body);
    for (final f in flecks) {
      final rise = ((time - f.delay) / 0.75).clamp(0.0, 1.0);
      if (rise <= 0) continue;
      final y =
          size.height * (1.05 - rise * 1.2) +
          (draining ? size.height * (1 - level) : 0);
      final x =
          size.width * (f.x + math.sin(rise * math.pi * 2 + f.spin) * f.sway);
      final s = f.size.r;
      if (bakery) {
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(f.spin + rise * math.pi);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: s * 2.2,
              height: s * 0.8,
            ),
            Radius.circular(s),
          ),
          Paint()..color = _sprinkles[f.hue].withValues(alpha: 0.9),
        );
        canvas.restore();
      } else {
        canvas.drawCircle(
          Offset(x, y),
          s,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        canvas.drawCircle(
          Offset(x - s * 0.3, y - s * 0.3),
          s * 0.22,
          Paint()..color = Colors.white.withValues(alpha: 0.5),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PourPainter old) => true;
}
