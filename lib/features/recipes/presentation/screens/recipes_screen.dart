import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe.dart';
import '../providers/recipes_provider.dart';
import '../../../cooking/domain/recipe_availability.dart';
import '../../../cooking/presentation/providers/recipe_availability_provider.dart';
import '../../../cooking/domain/cooking_session.dart';
import '../../../cooking/data/cooking_session_repository.dart';
import '../../../cooking/presentation/screens/cooking_steps_screen.dart';

class RecipesScreen extends ConsumerWidget {
  const RecipesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipesAsync = ref.watch(allRecipesProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Рецепты', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: recipesAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.accentOrange),
        ),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: AppTheme.errorRed),
                const SizedBox(height: 16),
                const Text(
                  'Ошибка загрузки рецептов',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  style: const TextStyle(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => ref.invalidate(allRecipesProvider),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentOrange,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  ),
                  child: const Text('Попробовать снова', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
        ),
        data: (recipes) {
          // ✅ ИСПРАВЛЕНО: убрана проверка на null, так как Riverpod гарантирует non-null в блоке data
          if (recipes.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.menu_book_outlined, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text(
                    'Нет доступных рецептов',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Добавьте рецепты в базу данных Firestore',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              _buildFilterTabs(),
              const SizedBox(height: 24),
              // ✅ ИСПРАВЛЕНО: убран .toList() после .map() в spread operator
              ...recipes.map((recipe) {
                try {
                  final availability = ref.watch(recipeAvailabilityProvider(recipe.ingredientsAsMaps));
                  return _buildRecipeCard(context, ref, recipe, availability);
                } catch (e) {
                  return _buildErrorRecipeCard(context, recipe, e.toString());
                }
              }),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterTabs() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterTab('Доступные', isActive: true),
          const SizedBox(width: 12),
          _buildFilterTab('Завтраки'),
          const SizedBox(width: 12),
          _buildFilterTab('Быстрые'),
          const SizedBox(width: 12),
          _buildFilterTab('Ужин'),
        ],
      ),
    );
  }

  Widget _buildFilterTab(String label, {bool isActive = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: isActive ? AppTheme.accentOrange : Colors.grey[100],
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isActive ? Colors.white : Colors.black87,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildRecipeCard(BuildContext context, WidgetRef ref, Recipe recipe, RecipeAvailability availability) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(24),
      ),
      child: InkWell(
        onTap: availability.isAvailable
            ? () => _startCookingSession(context, ref, recipe)
            : null,
        borderRadius: BorderRadius.circular(24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${recipe.totalTimeMin} мин • ${recipe.calories} ккал',
                    style: const TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: recipe.ingredients.take(3).map((ing) {
                      final isMissing = availability.missing.any(
                        (m) => m.name.toLowerCase().contains(ing.name.toLowerCase()),
                      );
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          // ✅ ОПЦИОНАЛЬНО: заменено withOpacity на withValues для устранения предупреждения
                          color: isMissing
                              ? AppTheme.errorRed.withValues(alpha: 0.1)
                              : AppTheme.primaryGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isMissing ? '${ing.name}, не хватает' : ing.name,
                          style: TextStyle(
                            color: isMissing ? AppTheme.errorRed : AppTheme.primaryGreen,
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                // ✅ ОПЦИОНАЛЬНО: заменено withOpacity на withValues
                color: availability.isAvailable
                    ? AppTheme.primaryGreen.withValues(alpha: 0.2)
                    : AppTheme.accentOrange.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                availability.isAvailable ? Icons.check_circle : Icons.warning_amber_rounded,
                color: availability.isAvailable ? AppTheme.primaryGreen : AppTheme.accentOrange,
                size: 32,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorRecipeCard(BuildContext context, Recipe recipe, String error) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.error, color: AppTheme.errorRed),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Ошибка: $error',
                  style: const TextStyle(color: AppTheme.errorRed, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _startCookingSession(BuildContext context, WidgetRef ref, Recipe recipe) async {
    try {
      final session = CookingSession(
        id: '',
        recipeId: recipe.id,
        recipeTitle: recipe.title,
        currentStep: 0,
        lockedIngredients: recipe.ingredients
            .map((ing) => LockedIngredient(
                  productId: '',
                  normalizedName: ing.name.toLowerCase(),
                  amount: ing.amount,
                ))
            .toList(),
        startedAt: DateTime.now(),
        status: 'active',
      );

      final sessionId = await ref
          .read(cookingSessionRepositoryProvider)
          .startSession(session);

      final updatedSession = session.copyWith(id: sessionId);

      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CookingStepsScreen(session: updatedSession),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка запуска приготовления: $e')),
        );
      }
    }
  }
}