import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/family_repository.dart';

/// Текущий ID семьи пользователя (null если нет семьи)
final currentFamilyIdProvider = StateNotifierProvider<FamilyIdNotifier, String?>((ref) {
  return FamilyIdNotifier(ref);
});

class FamilyIdNotifier extends StateNotifier<String?> {
  final Ref _ref;

  FamilyIdNotifier(this._ref) : super(null) {
    _load();
  }

  Future<void> _load() async {
    final repo = _ref.read(familyRepositoryProvider);
    state = await repo.getCurrentFamilyId();
  }

  void setFamilyId(String? id) => state = id;
}