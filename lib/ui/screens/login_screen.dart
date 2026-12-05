import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/theme.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../widgets/ambient.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/google_logo.dart';

/// Screen 1: the device owner signs in with Google.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Brand.night,
        body: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: Ambient(
                  builder: (_, t) => CustomPaint(painter: _Aurora(t)),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, state) => _Content(
                      state: state is Unauthenticated
                          ? state
                          : const Unauthenticated(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.state});

  final Unauthenticated state;

  @override
  Widget build(BuildContext context) {
    final soft = Colors.white.withValues(alpha: 0.72);
    // Scrolls on short screens; on tall ones the artwork takes the slack.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FadeSlideIn(child: _Wordmark()),
            SizedBox(
              height: math.max(150, constraints.maxHeight - 450),
              child: const Center(
                child: FittedBox(fit: BoxFit.scaleDown, child: _Collage()),
              ),
            ),
            const FadeSlideIn(order: 2, child: _Headline()),
            const SizedBox(height: 14),
            FadeSlideIn(
              order: 3,
              child: Text(
                state.boundEmail == null
                    ? 'Sign in as the device owner to start collecting feedback.'
                    : 'This device belongs to ${state.boundEmail}. Sign in with that account.',
                style: TextStyle(color: soft, fontSize: 16, height: 1.5),
              ),
            ),
            const SizedBox(height: 28),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              child: !state.configured
                  ? const _Banner(
                      'Firebase is not set up for this build. Add '
                      'android/app/google-services.json (see README) '
                      'and rebuild.',
                    )
                  : state.error == null
                  ? const SizedBox(width: double.infinity)
                  : _Banner(state.error!),
            ),
            FadeSlideIn(order: 4, child: _GoogleButton(state: state)),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_rounded, size: 14, color: soft),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Feedback is stored encrypted on this device.',
                    style: TextStyle(color: soft, fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          gradient: Brand.gradient(Brand.celebrate),
          borderRadius: BorderRadius.circular(13),
        ),
        child: const Icon(Icons.forum_rounded, color: Colors.white, size: 22),
      ),
      const SizedBox(width: 12),
      const Text(
        'Feedbackly',
        style: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
    ],
  );
}

class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: Colors.white,
      fontSize: 42,
      height: 1.08,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.6,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Every bug has', style: style),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Color(0xFFB79CFF), Color(0xFFFF7A9C), Brand.amber],
          ).createShader(bounds),
          child: const Text('a story.', style: style),
        ),
      ],
    );
  }
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.state});

  final Unauthenticated state;

  @override
  Widget build(BuildContext context) {
    final enabled = !state.busy && state.configured;
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        disabledBackgroundColor: Colors.white.withValues(alpha: 0.6),
        foregroundColor: Brand.night,
        minimumSize: const Size.fromHeight(60),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
      ),
      onPressed: enabled
          ? () => context.read<AuthBloc>().add(const AuthSignInRequested())
          : null,
      child: state.busy
          ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GoogleLogo(),
                SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'Continue with Google',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.font,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Floating sample cards that hint at what the app collects.
class _Collage extends StatelessWidget {
  const _Collage();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 340,
      height: 270,
      child: Ambient(
        builder: (context, t) {
          Widget float(
            double left,
            double top,
            double tilt,
            double phase,
            Widget child,
          ) => Positioned(
            left: left,
            top: top + math.sin(t * math.pi * 8 + phase) * 7,
            child: Transform.rotate(angle: tilt, child: child),
          );

          return Stack(
            clipBehavior: Clip.none,
            children: [
              float(
                6,
                20,
                -0.07,
                0,
                const _Card(
                  icon: Icons.bug_report_rounded,
                  colors: Brand.issue,
                  title: 'App froze on upload',
                  caption: 'Critical · Pixel 8a',
                ),
              ),
              float(
                92,
                106,
                0.06,
                2,
                const _Card(
                  icon: Icons.image_rounded,
                  colors: Brand.proof,
                  title: 'screenshot.png',
                  caption: 'Attached just now',
                ),
              ),
              float(
                24,
                190,
                -0.03,
                4,
                const _Card(
                  icon: Icons.favorite_rounded,
                  colors: Brand.aboutYou,
                  title: 'Thanks for telling us!',
                  caption: 'Saved securely',
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({
    required this.icon,
    required this.colors,
    required this.title,
    required this.caption,
  });

  final IconData icon;
  final List<Color> colors;
  final String title;
  final String caption;

  @override
  Widget build(BuildContext context) => Container(
    width: 242,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFF2A2152).withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x55000000),
          blurRadius: 24,
          offset: Offset(0, 12),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: Brand.gradient(colors),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: Colors.white, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                caption,
                maxLines: 1,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Slowly drifting colour glows.
class _Aurora extends CustomPainter {
  _Aurora(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    void glow(Color color, double x, double y, double radius) {
      final center = Offset(size.width * x, size.height * y);
      final r = size.width * radius;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [color.withValues(alpha: 0.55), color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: center, radius: r)),
      );
    }

    final a = t * math.pi * 2;
    glow(Brand.violet, 0.1 + 0.15 * math.sin(a), 0.18, 0.95);
    glow(Brand.coral, 0.95, 0.38 + 0.08 * math.cos(a), 0.75);
    glow(Brand.teal, 0.2 + 0.2 * math.cos(a), 0.95, 0.85);
  }

  @override
  bool shouldRepaint(_Aurora old) => old.t != t;
}

class _Banner extends StatelessWidget {
  const _Banner(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFE1E7),
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Text(message, style: const TextStyle(color: Color(0xFF7A0B27))),
      ),
    );
  }
}
