import 'dart:async';

import 'package:flutter/material.dart';

import '../utils/app_motion.dart';

class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.play,
    required this.child,
    this.onStarted,
  });

  final int index;
  final bool play;
  final Widget child;
  final VoidCallback? onStarted;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  Timer? _delayTimer;
  bool _initialized = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    final curved = CurvedAnimation(parent: _controller, curve: AppMotion.curve);
    _fade = curved;
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(curved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _controller.duration = AppMotion.duration(
      context,
      AppMotion.entranceDuration,
    );
    if (!widget.play) {
      _controller.value = 1;
      return;
    }

    final delay = AppMotion.staggerDelay(context, widget.index);
    if (delay == Duration.zero) {
      _start();
    } else {
      _delayTimer = Timer(delay, _start);
    }
  }

  void _start() {
    if (!mounted || _started) return;
    _started = true;
    widget.onStarted?.call();
    if (_controller.duration == Duration.zero) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      key: const ValueKey('staggered-entrance-fade'),
      opacity: _fade,
      child: SlideTransition(
        key: const ValueKey('staggered-entrance-slide'),
        position: _slide,
        textDirection: Directionality.of(context),
        child: widget.child,
      ),
    );
  }
}
