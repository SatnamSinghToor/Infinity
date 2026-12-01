import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'christmas_theme.dart';

/// Scroll-triggered enter animation for section children.
class ChristmasReveal extends StatefulWidget {
  const ChristmasReveal({
    super.key,
    required this.child,
    this.offset = 0.15,
    this.duration = ChristmasMotion.reveal,
  });

  final Widget child;
  final double offset;
  final Duration duration;

  @override
  State<ChristmasReveal> createState() => _ChristmasRevealState();
}

class _ChristmasRevealState extends State<ChristmasReveal> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _anim = CurvedAnimation(parent: _ctrl, curve: ChristmasMotion.curve);
  bool _triggered = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _check(ScrollNotification notification) {
    if (_triggered) return;
    final metrics = notification.metrics;
    final maxScroll = metrics.maxScrollExtent;
    final triggerPoint = maxScroll * (1 - widget.offset);
    if (metrics.pixels >= triggerPoint) {
      _triggered = true;
      _ctrl.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        _check(n);
        return false;
      },
      child: FadeTransition(
        opacity: _anim,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(_anim),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Scope that provides the nearest [ScrollController] so [Reveal] widgets
/// can hook into it without each one needing its own listener.
class ChristmasRevealScope extends InheritedWidget {
  const ChristmasRevealScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final ScrollController controller;

  static ScrollController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ChristmasRevealScope>();
    assert(scope != null, 'ChristmasRevealScope is missing above this widget.');
    return scope!.controller;
  }

  @override
  bool updateShouldNotify(ChristmasRevealScope old) => controller != old.controller;
}