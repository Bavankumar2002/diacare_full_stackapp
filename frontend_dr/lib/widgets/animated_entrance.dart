import 'package:flutter/material.dart';

class AnimatedStaggeredEntrance extends StatefulWidget {
  final int index;
  final Widget child;
  final int baseDelayMs;
  final int durationMs;

  const AnimatedStaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
    this.baseDelayMs = 60,
    this.durationMs = 420,
  });

  @override
  State<AnimatedStaggeredEntrance> createState() => _AnimatedStaggeredEntranceState();
}

class _AnimatedStaggeredEntranceState extends State<AnimatedStaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.durationMs),
    );
    final curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _opacity = curve;
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.07),
      end: Offset.zero,
    ).animate(curve);

    final delay = (widget.index * widget.baseDelayMs).clamp(0, 480);
    Future.delayed(Duration(milliseconds: delay), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
    );
  }
}
