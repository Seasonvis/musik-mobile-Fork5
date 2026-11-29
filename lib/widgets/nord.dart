import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Native rendering of the fixed Nord background from the web edition.
class NordBackdrop extends StatelessWidget {
  const NordBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: MusikColors.bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const RepaintBoundary(child: CustomPaint(painter: _NordPainter())),
          child,
        ],
      ),
    );
  }
}

class _NordPainter extends CustomPainter {
  const _NordPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-0.9, -1),
          end: Alignment(0.9, 1),
          colors: [Color(0xFF111722), MusikColors.bg, Color(0xFF0C1119)],
          stops: [0, 0.54, 1],
        ).createShader(rect),
    );
    canvas.drawCircle(
      Offset(size.width * 0.08, size.height * 0.12),
      size.shortestSide * 0.72,
      Paint()
        ..shader = RadialGradient(
          colors: [
            MusikColors.accent.withValues(alpha: 0.14),
            Colors.transparent,
          ],
        ).createShader(rect),
    );
    canvas.drawCircle(
      Offset(size.width * 0.96, -size.height * 0.05),
      size.shortestSide * 0.58,
      Paint()
        ..shader = RadialGradient(
          colors: [
            MusikColors.accent2.withValues(alpha: 0.09),
            Colors.transparent,
          ],
        ).createShader(rect),
    );

    final dots = Paint();
    const step = 22.0;
    for (double y = 8; y < size.height * 0.78; y += step) {
      final fade = (1 - y / (size.height * 0.78)).clamp(0.0, 1.0);
      dots.color = Colors.white.withValues(alpha: 0.055 * fade);
      for (double x = 8; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 0.65, dots);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class NordEntrance extends StatelessWidget {
  const NordEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = 10,
  });

  final Widget child;
  final Duration delay;
  final double offset;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context)?.disableAnimations == true) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MusikMotion.arrival + delay,
      curve: const Interval(0.08, 1, curve: MusikMotion.emphasized),
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, offset * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}

class NordSurface extends StatelessWidget {
  const NordSurface({
    super.key,
    required this.child,
    this.padding,
    this.radius = 20,
    this.highlight = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: MusikColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: highlight
              ? MusikColors.accent.withValues(alpha: 0.48)
              : MusikColors.line,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.19),
            blurRadius: 42,
            offset: const Offset(0, 16),
          ),
          if (highlight)
            BoxShadow(
              color: MusikColors.accent.withValues(alpha: 0.09),
              blurRadius: 28,
            ),
        ],
      ),
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );
  }
}

/// Six-bar motif used by the Nord web hero.
class NordEqualizer extends StatefulWidget {
  const NordEqualizer({
    super.key,
    this.color = MusikColors.accent,
    this.secondary = MusikColors.accent2,
    this.width = 108,
    this.height = 48,
  });

  final Color color;
  final Color secondary;
  final double width;
  final double height;

  @override
  State<NordEqualizer> createState() => _NordEqualizerState();
}

class _NordEqualizerState extends State<NordEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeOf(context)?.disableAnimations == true) {
      _controller.stop();
      _controller.value = 0.58;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _EqualizerPainter(
              progress: _controller.value,
              primary: widget.color,
              secondary: widget.secondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _EqualizerPainter extends CustomPainter {
  const _EqualizerPainter({
    required this.progress,
    required this.primary,
    required this.secondary,
  });

  final double progress;
  final Color primary;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    const values = [0.68, 0.92, 0.54, 1.0, 0.72, 0.88];
    final gap = size.width / (values.length * 2 - 1);
    final barWidth = math.max(5.0, gap * 0.62);
    for (var i = 0; i < values.length; i++) {
      final wave =
          0.74 +
          0.34 * math.sin(progress * math.pi + i * math.pi / values.length);
      final h = size.height * values[i] * wave.clamp(0.68, 1.08);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(i * gap * 2, size.height - h, barWidth, h),
        const Radius.circular(8),
      );
      canvas.drawRRect(rect, Paint()..color = i.isEven ? primary : secondary);
    }
  }

  @override
  bool shouldRepaint(covariant _EqualizerPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary;
}

class NordPressedScale extends StatefulWidget {
  const NordPressedScale({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<NordPressedScale> createState() => _NordPressedScaleState();
}

class _NordPressedScaleState extends State<NordPressedScale> {
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: widget.enabled
          ? (_) => setState(() => _pressed = true)
          : null,
      onPointerUp: widget.enabled
          ? (_) => setState(() => _pressed = false)
          : null,
      onPointerCancel: widget.enabled
          ? (_) => setState(() => _pressed = false)
          : null,
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1,
        duration: MusikMotion.duration(context, MusikMotion.fast),
        curve: MusikMotion.emphasized,
        child: widget.child,
      ),
    );
  }
}
