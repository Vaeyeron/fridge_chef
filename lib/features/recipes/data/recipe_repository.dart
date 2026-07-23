import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/recipe.dart';
import '../../../shared/models/firestore_paths.dart';

final recipeRepositoryProvider = Provider<RecipeRepository>((ref) {
  return RecipeRepository();
});

class RecipeRepository {
  Stream<List<Recipe>> watchAllRecipes() {
    return FirebaseFirestore.instance
        .collection(FirestorePaths.recipesCollection())
        .snapshots()
        .map((snap) => snap.docs.map((d) => Recipe.fromFirestore(d)).toList());
  }

  Future<Recipe?> getRecipe(String id) async {
    final doc = await FirebaseFirestore.instance
        .collection(FirestorePaths.recipesCollection())
        .doc(id)
        .get();
    if (!doc.exists) return null;
    return Recipe.fromFirestore(doc);
  }
}