import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'holi_theme.dart';

/// Scroll-triggered enter animation for section children.
class HoliReveal extends StatefulWidget {
  const HoliReveal({
    super.key,
    required this.child,
    this.offset = 0.15,
    this.duration = HoliMotion.reveal,
  });

  final Widget child;
  final double offset;
  final Duration duration;

  @override
  State<HoliReveal> createState() => _HoliRevealState();
}

class _HoliRevealState extends State<HoliReveal> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _anim = CurvedAnimation(parent: _ctrl, curve: HoliMotion.curve);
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
class HoliRevealScope extends InheritedWidget {
  const HoliRevealScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final ScrollController controller;

  static ScrollController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<HoliRevealScope>();
    assert(scope != null, 'HoliRevealScope is missing above this widget.');
    return scope!.controller;
  }

  @override
  bool updateShouldNotify(HoliRevealScope old) => controller != old.controller;
}