import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/cooking_session.dart';
import '../../data/cooking_session_repository.dart';

final activeSessionsProvider = StreamProvider<List<CookingSession>>((ref) {
  final repo = ref.watch(cookingSessionRepositoryProvider);
  return repo.watchActiveSessions();
});

/// Суммарные заблокированные количества по всем активным сессиям
final lockedQuantitiesProvider = Provider<Map<String, double>>((ref) {
  final sessionsAsync = ref.watch(activeSessionsProvider);
  final sessions = sessionsAsync.valueOrNull ?? [];

  final locked = <String, double>{};
  for (final session in sessions) {
    for (final ing in session.lockedIngredients) {
      locked[ing.normalizedName] =
          (locked[ing.normalizedName] ?? 0) + ing.amount;
    }
  }
  return locked;
});