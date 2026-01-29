import 'package:flutter/foundation.dart';

class CookingState {
  final String recipeId;
  final String recipeTitle;
  final List<String> steps;
  final int currentStep;

  CookingState({
    required this.recipeId,
    required this.recipeTitle,
    required this.steps,
    required this.currentStep,
  });

  CookingState copyWith({
    String? recipeId,
    String? recipeTitle,
    List<String>? steps,
    int? currentStep,
  }) {
    return CookingState(
      recipeId: recipeId ?? this.recipeId,
      recipeTitle: recipeTitle ?? this.recipeTitle,
      steps: steps ?? this.steps,
      currentStep: currentStep ?? this.currentStep,
    );
  }

  bool get isFinished => currentStep >= steps.length - 1;
}

// КЛЮЧЕВОЕ: теперь CookingManager имеет геттер isCooking
class CookingManager extends ValueNotifier<CookingState?> {
  CookingManager() : super(null);

  bool get isCooking => value != null;

  void startCooking(CookingState state) {
    value = state;
  }

  void updateStep(int step) {
    if (value != null) {
      value = value!.copyWith(currentStep: step);
    }
  }

  void finishCooking() {
    value = null;
  }

  void cancelCooking() {
    value = null;
  }
}

// Глобальный менеджер
final cookingManager = CookingManager();