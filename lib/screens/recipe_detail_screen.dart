// lib/screens/recipe_detail_screen.dart

import 'package:flutter/material.dart';
import '../models/recipe.dart';
import '../services/product_service.dart';
import '../services/recipe_service.dart';
import 'cooking_complete_screen.dart';

class RecipeDetailScreen extends StatefulWidget {
  final Recipe recipe;

  const RecipeDetailScreen({super.key, required this.recipe});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  bool _isCooking = false;
  Set<int> _completedSteps = {};

  // Определяет, есть ли ингредиент у пользователя
  bool _hasIngredient(String ingredientName) {
    // Автоматические ингредиенты всегда есть
    final alwaysAvailable = RecipeService.alwaysAvailableIngredients;
    if (alwaysAvailable.contains(ingredientName)) {
      return true;
    }

    // Проверяем продукты пользователя
    final userProducts = ProductService.products.map((p) => p.name).toSet();
    return userProducts.contains(ingredientName);
  }

  void _startCooking() {
    setState(() {
      _isCooking = true;
      _completedSteps = {};
    });
  }

  void _markStepComplete(int stepNumber) {
    setState(() {
      _completedSteps.add(stepNumber);
    });

    if (_completedSteps.length == widget.recipe.steps?.length) {
      Future.delayed(const Duration(milliseconds: 500), () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => CookingCompleteScreen(recipe: widget.recipe),
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;

    return Scaffold(
      appBar: AppBar(
        title: Text(recipe.title),
        backgroundColor: Colors.green,
      ),
      body: ListView(
        children: [
          // Изображение
          if (recipe.imageUrl != null && recipe.imageUrl!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(8),
              child: SizedBox(
                height: 200,
                child: Image.asset(
                  recipe.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey[300],
                      child: const Center(child: Text('Изображение недоступно')),
                    );
                  },
                ),
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Кнопка "Готовлю!" — только если есть ВСЕ ингредиенты
                if (!_isCooking && recipe.steps != null && recipe.steps!.isNotEmpty)
                  _buildCookingButton(recipe),

                const SizedBox(height: 16),
                Text('⏱️ ${recipe.prepTimeMin} мин • 🍽️ ${recipe.servings} порции', style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 8),
                if (recipe.category != null) Text('Категория: ${recipe.category}'),
                if (recipe.difficulty != null) Text('Сложность: ${recipe.difficulty}'),
                const SizedBox(height: 16),

                // Посуда
                if (recipe.equipment != null && recipe.equipment!.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Посуда:', style: TextStyle(fontWeight: FontWeight.bold)),
                      ...recipe.equipment!.map((e) => ListTile(title: Text(e))),
                    ],
                  ),

                // Ингредиенты с индикацией наличия
                const Text('Ингредиенты:', style: TextStyle(fontWeight: FontWeight.bold)),
                ...?recipe.detailedIngredients?.map((i) {
                  final hasIngredient = _hasIngredient(i.name);
                  return ListTile(
                    leading: hasIngredient
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : const Icon(Icons.cancel, color: Colors.red),
                    title: Text('${i.amount} ${i.unit} ${i.name}'),
                    subtitle: Text(i.preparation),
                    tileColor: hasIngredient ? Colors.green[50] : Colors.red[50],
                  );
                }) ?? [],

                const SizedBox(height: 16),

                // Шаги приготовления
                const Text('Приготовление:', style: TextStyle(fontWeight: FontWeight.bold)),
                if (recipe.steps != null && recipe.steps!.isNotEmpty)
                  ...recipe.steps!.map((step) {
                    final isCompleted = _completedSteps.contains(step.stepNumber);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      color: isCompleted ? Colors.green[100] : null,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Шаг ${step.stepNumber}: ${step.description}', style: const TextStyle(fontSize: 16)),
                            if (step.timeMin != null) Text('⏱️ ${step.timeMin} мин', style: const TextStyle(color: Colors.grey)),
                            if (_isCooking)
                              Align(
                                alignment: Alignment.centerRight,
                                child: OutlinedButton(
                                  onPressed: isCompleted ? null : () => _markStepComplete(step.stepNumber),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: Colors.green),
                                    backgroundColor: isCompleted ? Colors.green : null,
                                    foregroundColor: isCompleted ? Colors.white : Colors.green,
                                  ),
                                  child: Text(isCompleted ? '✓ Готово' : 'Выполнить'),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  })
                else
                  Text(recipe.instructions.replaceAll('\n', '\n\n')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Кнопка "Готовлю!" — активна только если все ингредиенты есть
  Widget _buildCookingButton(Recipe recipe) {
    final missing = recipe.ingredients.where((ing) => !_hasIngredient(ing)).toList();
    final canCook = missing.isEmpty;

    return Column(
      children: [
        if (!canCook)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                const Text('Нет: ', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                ...missing.map((ing) => Chip(
                  label: Text(ing),
                  backgroundColor: Colors.red[100],
                  labelStyle: const TextStyle(color: Colors.red),
                )),
              ],
            ),
          ),
        ElevatedButton(
          onPressed: canCook ? _startCooking : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: canCook ? Colors.green : Colors.grey,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          ),
          child: canCook
              ? const Text('Готовлю!', style: TextStyle(fontSize: 18))
              : const Text('Не хватает ингредиентов', style: TextStyle(fontSize: 16)),
        ),
      ],
    );
  }
} 