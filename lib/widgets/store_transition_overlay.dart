import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tnt_lh/core/brand.dart';

/// The store switch. It opens and closes at the store's icon in the top bar:
///   1. the next store's colour swells out of the tapped icon, its rim a soft
///      moving wave, bubbles (the café) or sprinkles (the bakery) drifting
///      out through it;
///   2. the icon rides out with it and settles, large, in the middle of the
///      screen: no card behind it, just a soft glow in the colour;
///   3. while the screen is covered the store swaps ([onTransitionPoint]);
///   4. the icon and the colour fold back into the top bar, where that store
///      is now the open one.
/// With reduced motion on it is a short fade instead.
class StoreTransitionOverlay extends StatefulWidget {
  final String brand;
  final Offset origin;
  final VoidCallback onTransitionPoint;
  final VoidCallback onComplete;

  const StoreTransitionOverlay({
    super.key,
    required this.brand,
    required this.origin,
    required this.onTransitionPoint,
    required this.onComplete,
  });

  static void show(
    BuildContext context, {
    required String brand,
    required Offset origin,
    required VoidCallback onTransitionPoint,
  }) {
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => StoreTransitionOverlay(
        brand: brand,
        origin: origin,
        onTransitionPoint: onTransitionPoint,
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
  static const _covered = 0.40; // the colour fills the screen
  static const _swapAt = 0.52; // the store changes behind the icon
  static const _closeFrom = 0.64; // it starts folding back
  static const _iconOut = (0.06, 0.40); // the icon travels to the middle
  static const _iconBack = (0.62, 0.94); // and back to the top bar

  @override
  void initState() {
    super.initState();
    final random = math.Random();
    _flecks = List.generate(26, (_) {
      return _Fleck(
        angle: random.nextDouble() * math.pi * 2,
        size: 3 + random.nextDouble() * 6,
        delay: random.nextDouble() * 0.3,
        speed: 0.7 + random.nextDouble() * 0.6,
        spin: random.nextDouble() * math.pi,
        hue: random.nextInt(_sprinkles.length),
      );
    });
    _controller =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1450),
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

  /// How open the colour is: 0 = folded into the icon, 1 = the whole screen.
  double _open(double t) {
    if (t < _covered) return Curves.easeInOutCubic.transform(t / _covered);
    if (t < _closeFrom) return 1;
    return 1 -
        Curves.easeInOutCubic.transform((t - _closeFrom) / (1 - _closeFrom));
  }

  /// Where the icon is between the top bar (0) and the middle (1).
  double _iconTravel(double t) {
    double span((double, double) s) =>
        ((t - s.$1) / (s.$2 - s.$1)).clamp(0.0, 1.0);
    if (t < _iconBack.$1) {
      return Curves.easeOutBack.transform(span(_iconOut)).clamp(0.0, 1.08);
    }
    return 1 - Curves.easeInOutCubic.transform(span(_iconBack));
  }

  @override
  Widget build(BuildContext context) {
    final color = Brands.color(widget.brand);
    final bakery = Brands.isBakery(widget.brand);
    final screen = MediaQuery.sizeOf(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          if (_calm) {
            final o = t < 0.5 ? t * 2 : 2 - t * 2;
            return Opacity(
              opacity: o.clamp(0.0, 1.0),
              child: ColoredBox(color: color),
            );
          }
          final open = _open(t);
          final travel = _iconTravel(t);
          // The icon grows from the top bar's size to a large mark, along a
          // slight curve rather than a straight line.
          final centre = screen.center(Offset.zero);
          final along = Offset.lerp(widget.origin, centre, travel)!;
          final bow =
              math.sin(travel.clamp(0.0, 1.0) * math.pi) * screen.width * 0.08;
          final iconAt = along.translate(
            widget.origin.dx > centre.dx ? -bow : bow,
            0,
          );
          final iconSize = 30 + (150 - 30) * travel.clamp(0.0, 1.05);
          final glow = ((travel - 0.4) / 0.6).clamp(0.0, 1.0);

          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _SwellPainter(
                    origin: widget.origin,
                    color: color,
                    open: open,
                    phase: t * math.pi * 6,
                    flecks: _flecks,
                    bakery: bakery,
                    time: t,
                  ),
                ),
              ),
              if (open > 0.02)
                Positioned(
                  left: iconAt.dx - iconSize,
                  top: iconAt.dy - iconSize,
                  width: iconSize * 2,
                  height: iconSize * 2,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // A soft light in the colour behind the icon, so it
                      // sits in the colour instead of on a card.
                      Opacity(
                        opacity: glow,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                Color.lerp(
                                  color,
                                  Colors.white,
                                  bakery ? 0.55 : 0.25,
                                )!,
                                color.withValues(alpha: 0),
                              ],
                            ),
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                      SizedBox.square(
                        dimension: iconSize,
                        child: _mark(bakery),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// The café's cup is line art in its own green: on the green it is drawn in
  /// white, as in the client's green logo. The cake keeps its colours.
  Widget _mark(bool bakery) {
    final image = Image.asset(Brands.mark(widget.brand), fit: BoxFit.contain);
    if (bakery) return image;
    return ColorFiltered(
      colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
      child: image,
    );
  }
}

/// A bubble (café) or a sprinkle (bakery) drifting out through the colour.
class _Fleck {
  final double angle, size, delay, speed, spin;
  final int hue;
  const _Fleck({
    required this.angle,
    required this.size,
    required this.delay,
    required this.speed,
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

class _SwellPainter extends CustomPainter {
  final Offset origin;
  final Color color;
  final double open, phase, time;
  final bool bakery;
  final List<_Fleck> flecks;

  _SwellPainter({
    required this.origin,
    required this.color,
    required this.open,
    required this.phase,
    required this.flecks,
    required this.bakery,
    required this.time,
  });

  /// A circle round [origin] whose rim ripples.
  Path _blob(double radius, double wave, double shift) {
    final path = Path();
    const steps = 120;
    for (var i = 0; i <= steps; i++) {
      final a = i / steps * math.pi * 2;
      final r =
          radius +
          math.sin(a * 7 + phase + shift) * wave +
          math.sin(a * 3 - phase * 0.6 + shift) * wave * 0.6;
      final p = origin + Offset(math.cos(a), math.sin(a)) * math.max(r, 0);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (open <= 0) return;
    // Far enough to reach the furthest corner, ripples included.
    final reach = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ].map((c) => (c - origin).distance).reduce(math.max);
    final radius = (reach + 48) * open;
    // A gentle ripple: never more than a tenth of the size, so the colour is a
    // round drop near the icon and only ripples once it is large.
    final wave = math.min(6 + 10 * math.sin(open * math.pi), radius * 0.1);

    // A lighter ring just ahead of the colour: its edge catching light.
    canvas.drawPath(
      _blob(radius + wave * 1.4, wave, 1.3),
      Paint()..color = Color.lerp(color, Colors.white, 0.4)!,
    );
    final body = _blob(radius, wave, 0);
    canvas.drawPath(body, Paint()..color = color);

    canvas.save();
    canvas.clipPath(body);
    for (final f in flecks) {
      final life = ((time - f.delay) / 0.8).clamp(0.0, 1.0);
      if (life <= 0 || life >= 1) continue;
      final d = reach * Curves.easeOut.transform(life) * f.speed;
      final a = f.angle + math.sin(life * math.pi * 2 + f.spin) * 0.12;
      final p = origin + Offset(math.cos(a), math.sin(a)) * d;
      final s = f.size;
      final fade = math.sin(life * math.pi);
      if (bakery) {
        canvas.save();
        canvas.translate(p.dx, p.dy);
        canvas.rotate(f.spin + life * math.pi * 1.5);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: s * 2.2,
              height: s * 0.8,
            ),
            Radius.circular(s),
          ),
          Paint()..color = _sprinkles[f.hue].withValues(alpha: 0.9 * fade),
        );
        canvas.restore();
      } else {
        canvas.drawCircle(
          p,
          s,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.4 * fade)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        canvas.drawCircle(
          p.translate(-s * 0.3, -s * 0.3),
          s * 0.22,
          Paint()..color = Colors.white.withValues(alpha: 0.55 * fade),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SwellPainter old) => true;
}
