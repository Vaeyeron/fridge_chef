import 'package:flutter/material.dart';
import 'models/product_item.dart';
import 'utils/product_loader.dart';

class CookingState {
  final String recipeId;
  final String recipeTitle;
  final List<String> steps;
  final List<Map<String, dynamic>> usedIngredients;
  final int currentStep;
  final bool isCompleted;

  CookingState({
    required this.recipeId,
    required this.recipeTitle,
    required this.steps,
    required this.usedIngredients,
    required this.currentStep,
    this.isCompleted = false,
  });

  CookingState copyWith({
    String? recipeId,
    String? recipeTitle,
    List<String>? steps,
    List<Map<String, dynamic>>? usedIngredients,
    int? currentStep,
    bool? isCompleted,
  }) {
    return CookingState(
      recipeId: recipeId ?? this.recipeId,
      recipeTitle: recipeTitle ?? this.recipeTitle,
      steps: steps ?? this.steps,
      usedIngredients: usedIngredients ?? this.usedIngredients,
      currentStep: currentStep ?? this.currentStep,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  bool get isFinished => isCompleted;
}

class CookingManager extends ValueNotifier<List<CookingState>> {
  CookingManager() : super([]);

  final Map<String, CookingState> _activeCookingSessions = {};
  
  Map<String, CookingState> get activeSessions => Map.from(_activeCookingSessions);
  
  void startCooking(CookingState state) {
    _activeCookingSessions[state.recipeId] = state;
    _notifyListeners();
  }
  
  void updateStep(String recipeId, int step) {
    if (_activeCookingSessions.containsKey(recipeId)) {
      _activeCookingSessions[recipeId] = _activeCookingSessions[recipeId]!.copyWith(currentStep: step);
      _notifyListeners();
    }
  }
  
  void finishCooking(String recipeId) {
    if (_activeCookingSessions.containsKey(recipeId)) {
      _activeCookingSessions[recipeId] = _activeCookingSessions[recipeId]!.copyWith(isCompleted: true);
      _cleanupCompletedSessions();
    }
  }
  
  void cancelCooking(String recipeId) {
    _activeCookingSessions.remove(recipeId);
    _notifyListeners();
  }
  
  bool isActive(String recipeId) {
    return _activeCookingSessions.containsKey(recipeId) && 
           !_activeCookingSessions[recipeId]!.isCompleted;
  }
  
  int getCurrentStep(String recipeId) {
    return _activeCookingSessions[recipeId]?.currentStep ?? 0;
  }
  
  void _cleanupCompletedSessions() {
    _activeCookingSessions.removeWhere((_, state) => state.isCompleted);
    _notifyListeners();
  }
  
  void _notifyListeners() {
    final activeSessionsList = _activeCookingSessions.values
        .where((state) => !state.isCompleted)
        .toList();
    value = activeSessionsList;
  }
  
  Map<String, double> getBlockedProducts(String? excludeRecipeId) {
    final blockedProducts = <String, double>{};
    
    for (final entry in _activeCookingSessions.entries) {
      if (entry.value.isCompleted) continue;
      if (excludeRecipeId != null && entry.key == excludeRecipeId) continue;
      
      for (final ingredient in entry.value.usedIngredients) {
        final name = ingredient['name'] as String;
        final amount = (ingredient['amount'] as num).toDouble();
        final unit = ingredient['unit'] as String;
        
        double baseAmount = amount;
        if (unit == 'кг') baseAmount *= 1000;
        if (unit == 'л') baseAmount *= 1000;
        
        blockedProducts[name] = (blockedProducts[name] ?? 0) + baseAmount;
      }
    }
    
    return blockedProducts;
  }
  
  Future<bool> canStartCooking({
    required String recipeId,
    required List<Map<String, dynamic>> usedIngredients,
  }) async {
    final availableProducts = await ProductLoader.loadUserProducts();
    final blockedProducts = getBlockedProducts(recipeId);
    
    for (final ingredient in usedIngredients) {
      final name = ingredient['name'] as String;
      final requiredAmount = (ingredient['amount'] as num).toDouble();
      final requiredUnit = ingredient['unit'] as String;
      
      if (_isAlwaysAvailable(name)) continue;
      
      final availableList = availableProducts[name]?.where((p) => !p.isExpired).toList() ?? [];
      double totalAvailableBase = 0.0;
      
      for (final product in availableList) {
        double productBase = product.amount;
        if (product.unit == 'кг') productBase *= 1000;
        if (product.unit == 'л') productBase *= 1000;
        totalAvailableBase += productBase;
      }
      
      final blockedBase = blockedProducts[name] ?? 0.0;
      final trulyAvailableBase = totalAvailableBase - blockedBase;
      
      double requiredBase = requiredAmount;
      if (requiredUnit == 'кг') requiredBase *= 1000;
      if (requiredUnit == 'л') requiredBase *= 1000;
      
      if (trulyAvailableBase < requiredBase) {
        return false;
      }
    }
    
    return true;
  }
  
  bool _isAlwaysAvailable(String ingredientName) {
    final normalized = ingredientName.toLowerCase().trim();
    
    final extendedAlwaysAvailable = [
      'вода',
      'соль',
      'сахар',
      'масло',
      'растительное масло',
      'сливочное масло', 
      'уксус',
      'черный перец',
      'ванильный сахар',
      'сода',
      'разрыхлитель'
    ];
    
    return extendedAlwaysAvailable.any((item) => normalized.contains(item));
  }
}

final cookingManager = CookingManager();