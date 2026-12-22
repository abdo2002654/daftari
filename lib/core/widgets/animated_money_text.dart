import 'package:flutter/material.dart';

import '../utils/app_motion.dart';
import '../utils/money.dart';

class AnimatedMoneyText extends StatelessWidget {
  const AnimatedMoneyText({
    super.key,
    required this.value,
    this.style,
    this.textAlign,
  });

  final int value;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: value),
      duration: AppMotion.duration(context, AppMotion.amountDuration),
      curve: AppMotion.curve,
      builder: (context, animatedValue, _) {
        return AnimatedDefaultTextStyle(
          style: style ?? DefaultTextStyle.of(context).style,
          duration: AppMotion.duration(context, AppMotion.switchDuration),
          curve: AppMotion.curve,
          child: Text(Money.format(animatedValue), textAlign: textAlign),
        );
      },
    );
  }
}
