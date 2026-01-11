// lib/screens/recipe_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/product.dart';
import '../models/recipe.dart';
import '../services/product_service.dart';
import '../services/recipe_service.dart';
import '../services/recipe_service.dart'; // ← должен быть

class RecipeDetailScreen extends StatefulWidget {
  final Recipe recipe;

  const RecipeDetailScreen({super.key, required this.recipe});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  List<MissingIngredientDetail> _getMissingIngredients() {
    return RecipeService.getMissingIngredients(widget.recipe, ProductService.products);
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final List<MissingIngredientDetail> missing = _getMissingIngredients();
    final canCook = missing.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(recipe.title),
        backgroundColor: Colors.orange,
        actions: [
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            onPressed: _shareRecipe,
            tooltip: 'Поделиться рецептом',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Картинка
            // Локальная картинка
            if (recipe.imageUrl != null && recipe.imageUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/images/${recipe.imageUrl!}',
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 200,
                      color: Colors.grey[300],
                      child: const Center(child: Icon(Icons.image, size: 48, color: Colors.grey)),
                    );
                  },
                ),
              ),
            if (recipe.imageUrl != null && recipe.imageUrl!.isNotEmpty)
              const SizedBox(height: 16),

            // Основная информация
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                Chip(label: Text('⏱️ Подготовка: ${recipe.prepTimeMin} мин')),
                if (recipe.cookTimeMin != null)
                  Chip(label: Text('🔥 Готовка: ${recipe.cookTimeMin} мин')),
                if (recipe.totalTimeMin != null)
                  Chip(label: Text('⏳ Всего: ${recipe.totalTimeMin} мин')),
                Chip(label: Text('🍽️ Порций: ${recipe.servings}')),
                if (recipe.calories != null) // ← НОВЫЙ ЧИП
                  Chip(label: Text('🔥 Калории: ${recipe.calories} ккал')),
                if (recipe.category != null) Chip(label: Text('🏷️ ${recipe.category}')),
                if (recipe.cuisine != null) Chip(label: Text('🌍 ${recipe.cuisine}')),
                if (recipe.difficulty != null) Chip(label: Text('💡 ${recipe.difficulty}')),
              ],
            ),
            const SizedBox(height: 16),

            // ✅ БЛОК "НЕДОСТАТОЧНО ИНГРЕДИЕНТОВ" — СРАЗУ ПОСЛЕ ОСНОВНОЙ ИНФОРМАЦИИ
            if (!canCook)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '❌ Недостаточно ингредиентов',
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...missing.map((m) {
                      final reqStr = '${m.requiredAmount.toStringAsFixed(m.requiredAmount % 1 == 0 ? 0 : 1)} ${m.requiredUnit}';
                      final availStr = '${m.availableAmount.toStringAsFixed(m.availableAmount % 1 == 0 ? 0 : 1)} ${m.availableUnit}';
                      return Text('• $reqStr ${m.name} (у вас $availStr)');
                    }).toList(),
                  ],
                ),
              ),

            // Посуда
            if (recipe.equipment != null && recipe.equipment!.isNotEmpty)
              _buildSection('Посуда / Оборудование', children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: recipe.equipment!
                      .map((e) => Chip(
                            label: Text(e),
                            backgroundColor: Colors.blue[100],
                            labelStyle: const TextStyle(fontWeight: FontWeight.w500),
                          ))
                      .toList(),
                ),
              ]),

            // Ингредиенты
            _buildIngredientsSection(recipe, missing),

            // Пошагово или инструкция
            if (recipe.steps != null && recipe.steps!.isNotEmpty)
              _buildSection('Пошагово', children: [
                ...recipe.steps!.map((step) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 30,
                          alignment: Alignment.centerRight,
                          child: Text(
                            '${step.stepNumber}.',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                step.description,
                                style: const TextStyle(fontSize: 16, height: 1.4),
                              ),
                              if (step.timeMin != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    '⏱️ ${step.timeMin} мин',
                                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ])
            else
              _buildSection('Инструкция', children: [
                Text(
                  recipe.instructions,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
              ]),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: ElevatedButton(
          onPressed: canCook ? _onCookingPressed : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: canCook ? Colors.orange : Colors.grey,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 4,
          ),
          child: canCook
              ? const Text('Готовлю!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))
              : const Text('Недостаточно ингредиентов', style: TextStyle(fontSize: 18)),
        ),
      ),
    );
  }

  Widget _buildIngredientsSection(Recipe recipe, List<MissingIngredientDetail> missing) {
    final missingNames = missing.map((m) => m.name).toSet();

    return _buildSection('Ингредиенты', children: [
      if (recipe.detailedIngredients != null && recipe.detailedIngredients!.isNotEmpty)
        ...recipe.detailedIngredients!.map((detail) {
          final name = detail.name ?? 'Без названия';
          final amount = detail.amount ?? 0.0;
          final unit = detail.unit ?? 'шт';

          final isMissing = missingNames.contains(name);
          final amountStr = amount == amount.toInt()
              ? amount.toInt().toString()
              : amount.toStringAsFixed(amount % 1 == 0 ? 0 : 1);
          final text = '$name — $amountStr $unit';

          return Chip(
            label: Text(text),
            backgroundColor: isMissing ? Colors.red[100] : Colors.green[100],
            labelStyle: TextStyle(
              color: isMissing ? Colors.red[900] : Colors.green[900],
              fontWeight: FontWeight.w500,
            ),
          );
        }).toList()
      else
        ...recipe.ingredients.map((ing) {
          final name = ing ?? 'Без названия';
          final isMissing = missing.any((m) => m.name == name);
          return Chip(
            label: Text(name),
            backgroundColor: isMissing ? Colors.red[100] : Colors.green[100],
            labelStyle: TextStyle(
              color: isMissing ? Colors.red[900] : Colors.green[900],
              fontWeight: FontWeight.w500,
            ),
          );
        }).toList(),
    ]);
  }

  void _shareRecipe() {
    final text = '''
${widget.recipe.title}

Ингредиенты:
${widget.recipe.detailedIngredients != null
        ? widget.recipe.detailedIngredients!.map((d) {
            final amount = d.amount ?? 0.0;
            final amountStr = amount == amount.toInt()
                ? amount.toInt().toString()
                : amount.toStringAsFixed(amount % 1 == 0 ? 0 : 1);
            return '• ${d.name} — $amountStr ${d.unit}';
          }).join('\n')
        : widget.recipe.ingredients.map((ing) => '• $ing').join('\n')}

Инструкция:
${widget.recipe.steps != null && widget.recipe.steps!.isNotEmpty
        ? widget.recipe.steps!.map((s) => '${s.stepNumber}. ${s.description}').join('\n')
        : widget.recipe.instructions}
''';
    Share.share(text);
  }

  void _onCookingPressed() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Готовка начата! Удачи! 👩‍🍳')),
    );
  }

  Widget _buildSection(String title, {required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ...children,
        const SizedBox(height: 24),
      ],
    );
  }
}