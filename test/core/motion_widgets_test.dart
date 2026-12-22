import 'package:daftari/core/utils/money.dart';
import 'package:daftari/core/widgets/animated_money_text.dart';
import 'package:daftari/core/widgets/press_scale.dart';
import 'package:daftari/core/widgets/staggered_entrance.dart';
import 'package:daftari/core/widgets/transaction_insertion_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('animated money reaches exact initial and updated values', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const AnimatedMoneyText(value: 123456)));
    expect(find.text(Money.format(0)), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(Money.format(123456)), findsOneWidget);

    await tester.pumpWidget(_app(const AnimatedMoneyText(value: 765432)));
    expect(find.text(Money.format(123456)), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(Money.format(765432)), findsOneWidget);
  });

  testWidgets('reduced motion is immediate at 1.5x text scale', (tester) async {
    await tester.pumpWidget(
      _app(
        const SizedBox(width: 280, child: AnimatedMoneyText(value: 987654321)),
        disableAnimations: true,
        textScale: 1.5,
      ),
    );

    expect(find.text(Money.format(987654321)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('staggered entrance runs only once across rebuilds', (
    tester,
  ) async {
    var started = 0;
    Widget entrance(String text) => _app(
      StaggeredEntrance(
        index: 0,
        play: true,
        onStarted: () => started++,
        child: Text(text),
      ),
    );

    await tester.pumpWidget(entrance('First'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(started, 1);
    expect(
      tester
          .widget<FadeTransition>(
            find.byKey(const ValueKey('staggered-entrance-fade')),
          )
          .opacity
          .value,
      1,
    );

    await tester.pumpWidget(entrance('Updated'));
    await tester.pump();
    expect(started, 1);
    expect(
      tester
          .widget<FadeTransition>(
            find.byKey(const ValueKey('staggered-entrance-fade')),
          )
          .opacity
          .value,
      1,
    );

    await tester.pumpWidget(
      _app(
        const Directionality(
          textDirection: TextDirection.rtl,
          child: StaggeredEntrance(index: 0, play: true, child: Text('RTL')),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester
          .widget<SlideTransition>(
            find.byKey(const ValueKey('staggered-entrance-slide')),
          )
          .textDirection,
      TextDirection.rtl,
    );
  });

  testWidgets('reduced motion skips stagger delays', (tester) async {
    var started = 0;
    await tester.pumpWidget(
      _app(
        StaggeredEntrance(
          index: 6,
          play: true,
          onStarted: () => started++,
          child: const Text('Immediate'),
        ),
        disableAnimations: true,
        textScale: 1.5,
      ),
    );

    expect(started, 1);
    expect(
      tester
          .widget<FadeTransition>(
            find.byKey(const ValueKey('staggered-entrance-fade')),
          )
          .opacity
          .value,
      1,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('press feedback scales down and returns to normal', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const PressScale(child: SizedBox(width: 80, height: 48)),
        disableAnimations: true,
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SizedBox)),
    );
    await tester.pump();

    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      0.97,
    );

    await gesture.up();
    await tester.pump();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
  });

  testWidgets('large lazy transaction lists animate only built rows', (
    tester,
  ) async {
    var builtRows = 0;
    var finishedFeedback = 0;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: ListView.builder(
            itemCount: 2001,
            itemBuilder: (context, index) {
              builtRows++;
              final row = SizedBox(
                height: 56,
                child: Text('Transaction $index'),
              );
              if (index != 0) return row;
              return TransactionInsertionFeedback(
                highlightColor: Theme.of(context).colorScheme.primary,
                onFinished: () => finishedFeedback++,
                child: row,
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(builtRows, lessThan(2001));
    expect(find.byType(TransactionInsertionFeedback), findsOneWidget);
    expect(find.text('Transaction 2000'), findsNothing);
    expect(finishedFeedback, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion completes insertion feedback after build', (
    tester,
  ) async {
    var finishedFeedback = 0;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => TransactionInsertionFeedback(
            highlightColor: Theme.of(context).colorScheme.primary,
            onFinished: () => setState(() => finishedFeedback++),
            child: const Text('New transaction'),
          ),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();

    expect(finishedFeedback, 1);
    expect(tester.takeException(), isNull);
  });
}

Widget _app(
  Widget child, {
  bool disableAnimations = false,
  double textScale = 1,
}) {
  return MaterialApp(
    builder: (context, content) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
        textScaler: TextScaler.linear(textScale),
      ),
      child: content!,
    ),
    home: Scaffold(body: Center(child: child)),
  );
}
