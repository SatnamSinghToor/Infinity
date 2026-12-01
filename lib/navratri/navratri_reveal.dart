import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'navratri_theme.dart';

/// Scroll-triggered enter animation for section children.
class NavratriReveal extends StatefulWidget {
  const NavratriReveal({
    super.key,
    required this.child,
    this.offset = 0.15,
    this.duration = NavratriMotion.reveal,
  });

  final Widget child;
  final double offset;
  final Duration duration;

  @override
  State<NavratriReveal> createState() => _NavratriRevealState();
}

class _NavratriRevealState extends State<NavratriReveal> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _anim = CurvedAnimation(parent: _ctrl, curve: NavratriMotion.curve);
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
class NavratriRevealScope extends InheritedWidget {
  const NavratriRevealScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final ScrollController controller;

  static ScrollController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<NavratriRevealScope>();
    assert(scope != null, 'NavratriRevealScope is missing above this widget.');
    return scope!.controller;
  }

  @override
  bool updateShouldNotify(NavratriRevealScope old) => controller != old.controller;
}