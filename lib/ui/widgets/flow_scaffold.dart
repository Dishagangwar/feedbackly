import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';
import 'fade_slide_in.dart';
import 'gradient_button.dart';

enum FlowStep {
  you('You', Icons.waving_hand_rounded, Brand.aboutYou),
  issue('Issue', Icons.bug_report_rounded, Brand.issue),
  proof('Proof', Icons.auto_awesome_rounded, Brand.proof);

  const FlowStep(this.label, this.icon, this.colors);
  final String label;
  final IconData icon;
  final List<Color> colors;
}

/// Shared layout for the three input screens: a collapsing gradient header,
/// a rounded content sheet and a pinned primary action.
class FlowScaffold extends StatelessWidget {
  const FlowScaffold({
    super.key,
    required this.step,
    required this.title,
    required this.subtitle,
    required this.children,
    required this.actionLabel,
    required this.onAction,
    this.busy = false,
    this.appBarActions,
  });

  static const double _expandedHeight = 224;
  static const double _lip = 28;

  final FlowStep step;
  final String title;
  final String subtitle;
  final List<Widget> children;
  final String actionLabel;
  final VoidCallback onAction;
  final bool busy;
  final List<Widget>? appBarActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Focus rings, chips and spinners pick up the colour of this step.
    final scheme = theme.colorScheme.copyWith(primary: step.colors.first);
    return Theme(
      data: theme.copyWith(
        colorScheme: scheme,
        inputDecorationTheme: AppTheme.inputs(scheme),
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: scheme.primary,
          selectionHandleColor: scheme.primary,
          selectionColor: scheme.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    expandedHeight: _expandedHeight,
                    backgroundColor: step.colors.first,
                    foregroundColor: Colors.white,
                    surfaceTintColor: Colors.transparent,
                    systemOverlayStyle: SystemUiOverlayStyle.light,
                    centerTitle: true,
                    title: _StepPills(current: step),
                    actions: appBarActions,
                    flexibleSpace: _Header(
                      step: step,
                      title: title,
                      subtitle: subtitle,
                    ),
                    bottom: PreferredSize(
                      preferredSize: const Size.fromHeight(_lip),
                      child: Container(
                        height: _lip,
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(_lip),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // A box adapter, not a lazy list: every field stays mounted.
                  SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final (index, child) in children.indexed)
                                FadeSlideIn(order: index + 1, child: child),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 512),
                  child: GradientButton(
                    label: actionLabel,
                    colors: step.colors,
                    busy: busy,
                    onPressed: onAction,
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

class _Header extends StatelessWidget {
  const _Header({
    required this.step,
    required this.title,
    required this.subtitle,
  });

  final FlowStep step;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final collapsed =
        MediaQuery.paddingOf(context).top + kToolbarHeight + FlowScaffold._lip;
    return LayoutBuilder(
      builder: (context, constraints) {
        final open =
            ((constraints.maxHeight - collapsed) /
                    (FlowScaffold._expandedHeight -
                        kToolbarHeight -
                        FlowScaffold._lip))
                .clamp(0.0, 1.0);
        return DecoratedBox(
          decoration: BoxDecoration(gradient: Brand.gradient(step.colors)),
          child: ClipRect(
            child: Stack(
              children: [
                const Positioned(top: -50, right: -40, child: _Bubble(180)),
                const Positioned(bottom: -30, left: -50, child: _Bubble(130)),
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: FlowScaffold._lip + 14,
                  child: Opacity(
                    // Gone well before it could slide under the toolbar.
                    opacity: ((open - 0.6) / 0.4).clamp(0.0, 1.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 32,
                                  height: 1.15,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        _Badge(icon: step.icon),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.size);

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: 0.1),
    ),
  );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 700),
    curve: Curves.easeOutBack,
    builder: (context, t, child) => Transform.rotate(
      angle: (1 - t) * -0.6,
      child: Transform.scale(scale: t, child: child),
    ),
    child: Container(
      width: 62,
      height: 62,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Icon(icon, color: Colors.white, size: 30),
    ),
  );
}

/// The current step stretches into a labelled pill; finished ones show a tick.
class _StepPills extends StatelessWidget {
  const _StepPills({required this.current});

  final FlowStep current;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Step ${current.index + 1} of ${FlowStep.values.length}: ${current.label}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final step in FlowStep.values)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 28,
              width: step == current ? 72 : 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: step == current
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(14),
              ),
              child: step == current
                  ? Text(
                      step.label,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: TextStyle(
                        color: step.colors.first,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  : step.index < current.index
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : Text(
                      '${step.index + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}
