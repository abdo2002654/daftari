import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

abstract final class AppMotion {
  static const amountDuration = Duration(milliseconds: 500);
  static const entranceDuration = Duration(milliseconds: 300);
  static const pressDuration = Duration(milliseconds: 200);
  static const switchDuration = Duration(milliseconds: 250);
  static const routeDuration = Duration(milliseconds: 250);
  static const highlightDuration = Duration(milliseconds: 900);
  static const staggerStep = Duration(milliseconds: 50);
  static const curve = Curves.easeOutCubic;

  static Duration duration(BuildContext context, Duration requested) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : requested;

  static Duration staggerDelay(BuildContext context, int index) =>
      duration(
        context,
        Duration(milliseconds: staggerStep.inMilliseconds * index),
      );

  static Widget fadeIn(Widget child) => _AppMotionFade(child: child);

  static CustomTransitionPage<void> fadeThroughPage({
    required BuildContext context,
    required GoRouterState state,
    required Widget child,
  }) {
    final transitionDuration = duration(context, routeDuration);
    return CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: transitionDuration,
      reverseTransitionDuration: transitionDuration,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: curve);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.98, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  static CustomTransitionPage<void> fadePage({
    required BuildContext context,
    required GoRouterState state,
    required Widget child,
  }) {
    final transitionDuration = duration(context, routeDuration);
    return CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: transitionDuration,
      reverseTransitionDuration: transitionDuration,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: curve),
          child: child,
        );
      },
    );
  }
}

class _AppMotionFade extends StatelessWidget {
  const _AppMotionFade({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.duration(context, AppMotion.routeDuration),
      curve: AppMotion.curve,
      child: child,
      builder: (context, opacity, child) =>
          Opacity(opacity: opacity, child: child),
    );
  }
}
