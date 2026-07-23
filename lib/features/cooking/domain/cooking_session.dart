import 'package:cloud_firestore/cloud_firestore.dart';

class LockedIngredient {
  final String productId;
  final String normalizedName;
  final double amount;

  const LockedIngredient({
    required this.productId,
    required this.normalizedName,
    required this.amount,
  });

  factory LockedIngredient.fromMap(Map<String, dynamic> map) => LockedIngredient(
        productId: map['productId'] as String? ?? '',
        normalizedName: map['normalizedName'] as String? ?? '',
        amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      );

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'normalizedName': normalizedName,
        'amount': amount,
      };
}

class CookingSession {
  final String id;
  final String recipeId;
  final String recipeTitle;
  final int currentStep;
  final List<LockedIngredient> lockedIngredients;
  final DateTime startedAt;
  final String status; // 'active' | 'paused' | 'completed'

  const CookingSession({
    required this.id,
    required this.recipeId,
    required this.recipeTitle,
    required this.currentStep,
    required this.lockedIngredients,
    required this.startedAt,
    required this.status,
  });

  // ✅ МЕТОД copyWith для создания копии с измененными полями
  CookingSession copyWith({
    String? id,
    String? recipeId,
    String? recipeTitle,
    int? currentStep,
    List<LockedIngredient>? lockedIngredients,
    DateTime? startedAt,
    String? status,
  }) {
    return CookingSession(
      id: id ?? this.id,
      recipeId: recipeId ?? this.recipeId,
      recipeTitle: recipeTitle ?? this.recipeTitle,
      currentStep: currentStep ?? this.currentStep,
      lockedIngredients: lockedIngredients ?? this.lockedIngredients,
      startedAt: startedAt ?? this.startedAt,
      status: status ?? this.status,
    );
  }

  factory CookingSession.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data()! as Map<String, dynamic>;

    // ✅ БЕЗОПАСНОЕ ПРЕОБРАЗОВАНИЕ СТАТУСА С FALLBACK
    final statusString = data['status'] as String? ?? 'active';
    final validStatuses = ['active', 'paused', 'completed'];
    final status = validStatuses.contains(statusString) ? statusString : 'active';

    // ✅ БЕЗОПАСНЫЙ ПАРСИНГ ШАГА
    final currentStepRaw = data['currentStep'] as num?;
    final currentStep = currentStepRaw != null ? currentStepRaw.toInt().clamp(0, 1000) : 0;

    // ✅ ИСПРАВЛЕННЫЙ ПАРСИНГ ЗАБЛОКИРОВАННЫХ ИНГРЕДИЕНТОВ (с явным типом)
    final lockedIngredientsRaw = data['lockedIngredients'] as List<dynamic>?;
    final List<LockedIngredient> lockedIngredients = lockedIngredientsRaw != null
        ? lockedIngredientsRaw
            .whereType<Map<String, dynamic>>()
            .map((e) => LockedIngredient.fromMap(e))
            .toList()
        : [];

    // ✅ БЕЗОПАСНЫЙ ПАРСИНГ ДАТЫ
    final startedAtTimestamp = data['startedAt'] as Timestamp?;
    final startedAt = startedAtTimestamp != null
        ? startedAtTimestamp.toDate()
        : DateTime.now();

    return CookingSession(
      id: doc.id,
      recipeId: data['recipeId'] as String? ?? '',
      recipeTitle: data['recipeTitle'] as String? ?? 'Без названия',
      currentStep: currentStep,
      lockedIngredients: lockedIngredients, // ← Тип теперь совпадает!
      startedAt: startedAt,
      status: status,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'recipeId': recipeId,
        'recipeTitle': recipeTitle,
        'currentStep': currentStep,
        'lockedIngredients': lockedIngredients.map((e) => e.toMap()).toList(),
        'startedAt': Timestamp.fromDate(startedAt),
        'status': status,
      };
}