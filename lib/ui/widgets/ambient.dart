import 'package:flutter/material.dart';

/// Drives decorative motion for a limited time and then rests, which saves
/// battery. Stays still when the system asks to reduce motion.
class Ambient extends StatefulWidget {
  const Ambient({
    super.key,
    required this.builder,
    this.duration = const Duration(seconds: 16),
  });

  /// [t] runs from 0 to 1 over [duration].
  final Widget Function(BuildContext context, double t) builder;
  final Duration duration;

  @override
  State<Ambient> createState() => _AmbientState();
}

class _AmbientState extends State<Ambient> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => widget.builder(context, _controller.value),
  );
}
