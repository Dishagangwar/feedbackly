import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/theme.dart';
import '../../blocs/feedback_form/feedback_form_bloc.dart';
import '../../blocs/redirect/redirect_bloc.dart';
import '../widgets/ambient.dart';
import '../widgets/fade_slide_in.dart';

/// Screen 5: confirmation, then automatically back to User Details.
class ThankYouScreen extends StatelessWidget {
  const ThankYouScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => RedirectBloc()..add(const RedirectStarted()),
      child: BlocListener<RedirectBloc, int>(
        listenWhen: (previous, current) => current == 0,
        listener: (context, _) {
          context.read<FeedbackFormBloc>().add(const DraftStarted());
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
        child: const _ThankYouView(),
      ),
    );
  }
}

class _ThankYouView extends StatelessWidget {
  const _ThankYouView();

  @override
  Widget build(BuildContext context) {
    void leaveNow() => context.read<RedirectBloc>().add(const RedirectNow());
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) leaveNow();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          body: DecoratedBox(
            decoration: BoxDecoration(
              gradient: Brand.gradient(Brand.celebrate),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: Ambient(
                        duration: const Duration(milliseconds: 3200),
                        builder: (_, t) => CustomPaint(painter: _Confetti(t)),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppTheme.gutter),
                      child: Column(
                        children: [
                          const _SuccessMark(),
                          const SizedBox(height: 32),
                          const FadeSlideIn(
                            order: 4,
                            child: Text(
                              'Thank you!',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 44,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const FadeSlideIn(
                            order: 5,
                            child: Text(
                              'Your feedback has been saved.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          const SizedBox(height: 44),
                          const _Countdown(),
                          const SizedBox(height: 28),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Brand.violet,
                              minimumSize: const Size(180, 54),
                            ),
                            onPressed: leaveNow,
                            child: const Text(
                              'Start now',
                              style: TextStyle(
                                fontFamily: AppTheme.font,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A ring that empties as the redirect approaches.
class _Countdown extends StatelessWidget {
  const _Countdown();

  @override
  Widget build(BuildContext context) {
    final total = context.read<RedirectBloc>().seconds;
    return BlocBuilder<RedirectBloc, int>(
      builder: (context, seconds) => Column(
        children: [
          SizedBox.square(
            dimension: 62,
            child: Stack(
              fit: StackFit.expand,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(end: seconds / total),
                  duration: const Duration(milliseconds: 900),
                  builder: (_, value, _) => CircularProgressIndicator(
                    value: value,
                    strokeWidth: 5,
                    strokeCap: StrokeCap.round,
                    color: Colors.white,
                    backgroundColor: Colors.white24,
                  ),
                ),
                Center(
                  child: ExcludeSemantics(
                    child: Text(
                      '$seconds',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Ready for the next entry in $seconds s',
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// A white disc pops in with a halo, then the tick draws itself.
class _SuccessMark extends StatelessWidget {
  const _SuccessMark();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1000),
      builder: (context, t, _) => Transform.scale(
        scale: Curves.easeOutBack.transform((t * 2).clamp(0, 1).toDouble()),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(
            color: Colors.white24,
            shape: BoxShape.circle,
          ),
          child: CustomPaint(
            size: const Size.square(128),
            painter: _TickPainter(
              Curves.easeInOut.transform(
                ((t - 0.4) / 0.6).clamp(0, 1).toDouble(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TickPainter extends CustomPainter {
  _TickPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    canvas.drawCircle(
      size.center(Offset.zero),
      w / 2,
      Paint()..color = Colors.white,
    );
    if (progress == 0) return;
    final tick = Path()
      ..moveTo(w * 0.29, w * 0.52)
      ..lineTo(w * 0.44, w * 0.66)
      ..lineTo(w * 0.72, w * 0.37);
    final metric = tick.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = Brand.violet
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.09
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) => old.progress != progress;
}

/// One burst of paper that falls and fades. Seeded, so it is repeatable.
class _Confetti extends CustomPainter {
  _Confetti(this.t);

  final double t;

  static const List<Color> _colors = [
    Colors.white,
    Brand.amber,
    Color(0xFF6EF2C5),
    Color(0xFFFFB3C6),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0 || t == 1) return;
    final random = math.Random(7);
    final origin = Offset(size.width / 2, size.height * 0.3);
    for (var i = 0; i < 90; i++) {
      final angle = random.nextDouble() * math.pi * 2;
      final speed = 0.25 + random.nextDouble() * 0.75;
      final spread = Curves.easeOutCubic.transform(t) * speed * size.width;
      final position =
          origin +
          Offset(math.cos(angle) * spread * 0.8, math.sin(angle) * spread) +
          Offset(0, t * t * size.height * 0.45);
      canvas
        ..save()
        ..translate(position.dx, position.dy)
        ..rotate(angle + t * 9 * speed)
        ..drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-4, -6, 8, 12),
            const Radius.circular(2),
          ),
          Paint()
            ..color = _colors[i % _colors.length].withValues(
              alpha: (1 - t).clamp(0, 1).toDouble(),
            ),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti old) => old.t != t;
}
