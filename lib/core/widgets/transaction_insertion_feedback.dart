import 'dart:async';

import 'package:flutter/material.dart';

import '../utils/app_motion.dart';

class TransactionInsertionFeedback extends StatefulWidget {
  const TransactionInsertionFeedback({
    super.key,
    required this.child,
    required this.highlightColor,
    required this.onFinished,
    this.delayIndex = 0,
  });

  final Widget child;
  final Color highlightColor;
  final VoidCallback onFinished;
  final int delayIndex;

  @override
  State<TransactionInsertionFeedback> createState() =>
      _TransactionInsertionFeedbackState();
}

class _TransactionInsertionFeedbackState
    extends State<TransactionInsertionFeedback>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _entrance;
  Timer? _delayTimer;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _entrance = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.35, curve: AppMotion.curve),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.duration != null) return;
    _controller.duration = AppMotion.duration(
      context,
      AppMotion.highlightDuration,
    );
    if (_controller.duration == Duration.zero) {
      _controller.value = 1;
    } else {
      final delay = AppMotion.staggerDelay(context, widget.delayIndex);
      if (delay == Duration.zero) {
        _controller.forward();
      } else {
        _delayTimer = Timer(delay, () {
          if (mounted) _controller.forward();
        });
      }
    }
  }

  void _finish() {
    if (_finished || !mounted) return;
    _finished = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizeTransition(
      sizeFactor: _entrance,
      alignment: AlignmentDirectional.topCenter,
      child: FadeTransition(
        opacity: _entrance,
        child: AnimatedBuilder(
          animation: _controller,
          child: widget.child,
          builder: (context, child) {
            final alpha = 0.16 * (1 - _controller.value);
            return ColorFiltered(
              colorFilter: ColorFilter.mode(
                widget.highlightColor.withValues(alpha: alpha),
                BlendMode.srcATop,
              ),
              child: child,
            );
          },
        ),
      ),
    );
  }
}
