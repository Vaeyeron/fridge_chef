// lib/screens/recipe_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/product.dart';
import '../models/recipe.dart';
import '../services/product_service.dart';
import '../services/recipe_service.dart'; // ← для alwaysAvailableIngredients
import '../utils/ingredient_normalizer.dart';
import '../utils/unit_converter.dart';

class RecipeDetailScreen extends StatefulWidget {
  final Recipe recipe;

  const RecipeDetailScreen({super.key, required this.recipe});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  String _normalize(String name) {
    return IngredientNormalizer.normalize(name);
  }

  // ✅ Получаем ВСЕ доступные ингредиенты: свои + всегда есть
  List<AvailableIngredient> _getAvailableIngredients() {
    final List<AvailableIngredient> available = [];

    // 1. Добавляем продукты пользователя
    for (final product in ProductService.products) {
      available.add(AvailableIngredient(
        name: product.name,
        normalized: _normalize(product.name),
        amount: product.amount,
        unit: product.unit,
      ));
    }

    // 2. Добавляем "всегда есть" с большим количеством (например, 9999)
    for (final ing in RecipeService.alwaysAvailableIngredients) {
      // Определяем разумную единицу
      String unit = 'г';
      if (ing == 'вода') unit = 'мл';
      if (ing == 'растительное масло') unit = 'мл';

      available.add(AvailableIngredient(
        name: ing,
        normalized: _normalize(ing),
        amount: 9999, // "неограниченно"
        unit: unit,
      ));
    }

    return available;
  }

  List<MissingIngredient> _getMissingIngredients() {
    final List<MissingIngredient> missing = [];
    final availableList = _getAvailableIngredients();

    if (widget.recipe.detailedIngredients == null) {
      for (final ing in widget.recipe.ingredients) {
        final normalized = _normalize(ing);
        final has = availableList.any((a) => a.normalized == normalized);
        if (!has) {
          missing.add(MissingIngredient(name: ing, amount: 1, unit: 'шт'));
        }
      }
      return missing;
    }

    // Сравниваем с учётом количества и "всегда есть"
    for (final required in widget.recipe.detailedIngredients!) {
      final requiredName = required.name;
      final requiredAmount = required.amount;
      final requiredUnit = required.unit;
      final normalizedRequired = _normalize(requiredName);

      double availableInBase = 0;

      for (final avail in availableList) {
        if (avail.normalized == normalizedRequired) {
          if (UnitConverter.canCompare(avail.unit, requiredUnit)) {
            final availInBase = UnitConverter.convertToBase(avail.amount, avail.unit);
            availableInBase += availInBase;
          }
        }
      }

      final requiredInBase = UnitConverter.convertToBase(requiredAmount, requiredUnit);

      if (availableInBase < requiredInBase) {
        final neededInBase = requiredInBase - availableInBase;
        
        double displayAmount = neededInBase;
        String displayUnit = requiredUnit;

        final lowerUnit = requiredUnit.toLowerCase();
        if ((lowerUnit.contains('л') || lowerUnit.contains('литр')) && displayAmount >= 1000) {
          displayAmount /= 1000;
          displayUnit = 'л';
        } else if ((lowerUnit.contains('кг') || lowerUnit.contains('килограмм')) && displayAmount >= 1000) {
          displayAmount /= 1000;
          displayUnit = 'кг';
        }

        missing.add(MissingIngredient(
          name: requiredName,
          amount: displayAmount,
          unit: displayUnit,
        ));
      }
    }

    return missing;
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final missing = _getMissingIngredients();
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
            if (recipe.imageUrl != null && recipe.imageUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  recipe.imageUrl!,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 200,
                      color: Colors.grey[300],
                      child: const Center(child: Icon(Icons.error, size: 48)),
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
                if (recipe.category != null) Chip(label: Text('🏷️ ${recipe.category}')),
                if (recipe.cuisine != null) Chip(label: Text('🌍 ${recipe.cuisine}')),
                if (recipe.difficulty != null) Chip(label: Text('💡 ${recipe.difficulty}')),
              ],
            ),
            const SizedBox(height: 16),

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

            // Пошагово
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

            // Статус недостатка
            if (!canCook)
              Container(
                padding: const EdgeInsets.all(12),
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
                    const SizedBox(height: 6),
                    Text('Не хватает:'),
                    ...missing.map((m) {
                      final amountStr = m.amount == m.amount.toInt()
                          ? m.amount.toInt().toString()
                          : m.amount.toStringAsFixed(m.amount % 1 == 0 ? 0 : 1);
                      return Text('• ${m.name} — $amountStr ${m.unit}');
                    }).toList(),
                  ],
                ),
              ),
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

  Widget _buildIngredientsSection(Recipe recipe, List<MissingIngredient> missing) {
    return _buildSection('Ингредиенты', children: [
      if (recipe.detailedIngredients != null && recipe.detailedIngredients!.isNotEmpty)
        ...recipe.detailedIngredients!.map((detail) {
          final isMissing = missing.any((m) => m.name == detail.name);
          final amountStr = detail.amount == detail.amount.toInt()
              ? detail.amount.toInt().toString()
              : detail.amount.toStringAsFixed(detail.amount % 1 == 0 ? 0 : 1);
          final text = '${detail.name} — $amountStr ${detail.unit}';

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
          final isMissing = missing.any((m) => m.name == ing);
          return Chip(
            label: Text(ing),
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
            final amountStr = d.amount == d.amount.toInt()
                ? d.amount.toInt().toString()
                : d.amount.toStringAsFixed(d.amount % 1 == 0 ? 0 : 1);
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

// Вспомогательные классы
class AvailableIngredient {
  final String name;
  final String normalized;
  final double amount;
  final String unit;

  AvailableIngredient({
    required this.name,
    required this.normalized,
    required this.amount,
    required this.unit,
  });
}

class MissingIngredient {
  final String name;
  final double amount;
  final String unit;

  MissingIngredient({required this.name, required this.amount, required this.unit});
}