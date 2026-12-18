import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:vitafolio/features/tutorial/tutorial_step.dart';

@immutable
class TutorialState {
  final bool isActive;
  final int currentIndex;
  final List<TutorialStep> steps;
  final bool hasCompletedBefore;

  const TutorialState({
    this.isActive = false,
    this.currentIndex = 0,
    this.steps = const [],
    this.hasCompletedBefore = false,
  });

  TutorialStep? get currentStep =>
      (isActive && currentIndex >= 0 && currentIndex < steps.length)
          ? steps[currentIndex]
          : null;

  TutorialState copyWith({
    bool? isActive,
    int? currentIndex,
    List<TutorialStep>? steps,
    bool? hasCompletedBefore,
  }) {
    return TutorialState(
      isActive: isActive ?? this.isActive,
      currentIndex: currentIndex ?? this.currentIndex,
      steps: steps ?? this.steps,
      hasCompletedBefore: hasCompletedBefore ?? this.hasCompletedBefore,
    );
  }
}

class TutorialController extends StateNotifier<TutorialState> {
  TutorialController() : super(const TutorialState());

  static const String _flagFileName = 'tutorial_completed.flag';

  Future<bool> hasCompletedTutorial() async {
    try {
      final docDir = await getApplicationDocumentsDirectory();
      final file = File(p.join(docDir.path, _flagFileName));
      final exists = await file.exists();
      state = state.copyWith(hasCompletedBefore: exists);
      return exists;
    } catch (_) {
      return state.hasCompletedBefore;
    }
  }

  Future<void> _markCompleted() async {
    state = state.copyWith(hasCompletedBefore: true);
    try {
      final docDir = await getApplicationDocumentsDirectory();
      final file = File(p.join(docDir.path, _flagFileName));
      await file.writeAsString('completed', flush: true);
    } catch (_) {
      // Ignore persistence errors in test/restricted environments
    }
  }

  void start(List<TutorialStep> steps) {
    if (steps.isEmpty) return;
    state = state.copyWith(
      isActive: true,
      currentIndex: 0,
      steps: steps,
    );
  }

  void next() {
    if (!state.isActive) return;
    if (state.currentIndex + 1 >= state.steps.length) {
      finish();
    } else {
      state = state.copyWith(currentIndex: state.currentIndex + 1);
    }
  }

  void previous() {
    if (!state.isActive || state.currentIndex <= 0) return;
    state = state.copyWith(currentIndex: state.currentIndex - 1);
  }

  Future<void> skip() async {
    state = state.copyWith(isActive: false);
    await _markCompleted();
  }

  Future<void> finish() async {
    state = state.copyWith(isActive: false);
    await _markCompleted();
  }
}

final tutorialControllerProvider =
    StateNotifierProvider<TutorialController, TutorialState>(
      (ref) => TutorialController(),
    );
