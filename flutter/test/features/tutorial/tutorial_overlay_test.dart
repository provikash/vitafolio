import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vitafolio/features/tutorial/tutorial_controller.dart';
import 'package:vitafolio/features/tutorial/tutorial_overlay.dart';
import 'package:vitafolio/features/tutorial/tutorial_step.dart';

void main() {
  testWidgets('TutorialOverlay highlights target widget with heading and advances steps', (
    tester,
  ) async {
    final firstKey = GlobalKey();
    final secondKey = GlobalKey();

    late WidgetRef capturedRef;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              capturedRef = ref;
              return Stack(
                children: [
                  Scaffold(
                    body: Column(
                      children: [
                        ElevatedButton(
                          key: firstKey,
                          onPressed: () {},
                          child: const Text('First Target'),
                        ),
                        const SizedBox(height: 40),
                        ElevatedButton(
                          key: secondKey,
                          onPressed: () {},
                          child: const Text('Second Target'),
                        ),
                      ],
                    ),
                  ),
                  const TutorialOverlay(),
                ],
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('Step 1 of 2'), findsNothing);

    capturedRef.read(tutorialControllerProvider.notifier).start([
      TutorialStep(
        id: 'step-1',
        targetKey: firstKey,
        heading: 'Welcome to Step One',
        description: 'This explains the first widget.',
      ),
      TutorialStep(
        id: 'step-2',
        targetKey: secondKey,
        heading: 'Welcome to Step Two',
        description: 'This explains the second widget.',
      ),
    ]);

    await tester.pumpAndSettle();

    expect(find.text('Step 1 of 2'), findsOneWidget);
    expect(find.text('Welcome to Step One'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Step 2 of 2'), findsOneWidget);
    expect(find.text('Welcome to Step Two'), findsOneWidget);
    expect(find.text('Finish'), findsOneWidget);

    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();

    expect(find.text('Step 2 of 2'), findsNothing);
    expect(capturedRef.read(tutorialControllerProvider).isActive, isFalse);
  });
}
