import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vitafolio/app/constants/app_spacing.dart';
import 'package:vitafolio/features/tutorial/tutorial_controller.dart';

/// Interactive coach-mark overlay that blurs everything on screen except the
/// highlighted target widget, and shows a heading + description card.
class TutorialOverlay extends ConsumerStatefulWidget {
  const TutorialOverlay({super.key});

  @override
  ConsumerState<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends ConsumerState<TutorialOverlay> {
  Rect? _targetRect;
  String? _lastStepId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleRectMeasure();
  }

  void _scheduleRectMeasure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _measureTarget();
    });
  }

  Future<void> _measureTarget() async {
    final step = ref.read(tutorialControllerProvider).currentStep;
    if (step == null) return;

    final targetContext = step.targetKey.currentContext;
    if (targetContext != null && _lastStepId != step.id) {
      _lastStepId = step.id;
      try {
        await Scrollable.ensureVisible(
          targetContext,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: 0.35,
        );
      } catch (_) {
        // Target may not be inside a Scrollable (e.g., FAB)
      }
    }

    if (!mounted) return;
    final renderBox =
        step.targetKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final topLeft = renderBox.localToGlobal(Offset.zero);
    final rawRect = topLeft & renderBox.size;
    final padded = Rect.fromLTRB(
      rawRect.left - step.padding.left,
      rawRect.top - step.padding.top,
      rawRect.right + step.padding.right,
      rawRect.bottom + step.padding.bottom,
    );

    if (_targetRect != padded) {
      setState(() {
        _targetRect = padded;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tutorial = ref.watch(tutorialControllerProvider);
    final step = tutorial.currentStep;
    if (!tutorial.isActive || step == null) {
      _lastStepId = null;
      return const SizedBox.shrink();
    }

    _scheduleRectMeasure();

    final media = MediaQuery.of(context);
    final screenSize = media.size;
    final rect = _targetRect ??
        Rect.fromCenter(
          center: Offset(screenSize.width / 2, screenSize.height / 2),
          width: 120,
          height: 60,
        );

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final controller = ref.read(tutorialControllerProvider.notifier);

    final showCardBelow = rect.center.dy < screenSize.height * 0.52;
    final isLast = tutorial.currentIndex == tutorial.steps.length - 1;

    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            // Blurred backdrop with an even-odd cutout keeping ONLY the target widget sharp & open
            ClipPath(
              clipper: _SpotlightClipper(
                targetRect: rect,
                borderRadius: step.borderRadius,
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 7.5, sigmaY: 7.5),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.54),
                ),
              ),
            ),

            // Glowing highlight ring around the open widget
            Positioned(
              left: rect.left,
              top: rect.top,
              width: rect.width,
              height: rect.height,
              child: IgnorePointer(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(step.borderRadius),
                    border: Border.all(
                      color: colorScheme.primary,
                      width: 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.primary.withValues(alpha: 0.35),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Interactive Tutorial Card with Heading
            Positioned(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              top: showCardBelow
                  ? (rect.bottom + 14).clamp(
                      media.padding.top + 12,
                      screenSize.height - 250,
                    )
                  : null,
              bottom: showCardBelow
                  ? null
                  : (screenSize.height - rect.top + 14).clamp(
                      media.padding.bottom + 16,
                      screenSize.height - 250,
                    ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Card(
                      key: ValueKey(step.id),
                      elevation: 10,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: colorScheme.primary.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primaryContainer,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    step.icon,
                                    size: 18,
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerHigh,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Step ${tutorial.currentIndex + 1} of ${tutorial.steps.length}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                TextButton(
                                  onPressed: controller.skip,
                                  child: const Text('Skip'),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              step.heading,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              step.description,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (tutorial.currentIndex > 0)
                                  OutlinedButton(
                                    onPressed: controller.previous,
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 40),
                                    ),
                                    child: const Text('Back'),
                                  ),
                                const SizedBox(width: AppSpacing.sm),
                                FilledButton.icon(
                                  onPressed: controller.next,
                                  icon: Icon(
                                    isLast
                                        ? Icons.check_circle_outline
                                        : Icons.arrow_forward,
                                    size: 18,
                                  ),
                                  label: Text(isLast ? 'Finish' : 'Next'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpotlightClipper extends CustomClipper<Path> {
  final Rect targetRect;
  final double borderRadius;

  const _SpotlightClipper({
    required this.targetRect,
    required this.borderRadius,
  });

  @override
  Path getClip(Size size) {
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(
        RRect.fromRectAndRadius(
          targetRect,
          Radius.circular(borderRadius),
        ),
      );
  }

  @override
  bool shouldReclip(covariant _SpotlightClipper oldClipper) {
    return oldClipper.targetRect != targetRect ||
        oldClipper.borderRadius != borderRadius;
  }
}
