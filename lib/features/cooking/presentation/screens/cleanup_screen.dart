import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/always_available.dart'; // Убедитесь, что этот файл существует
import '../../domain/cooking_session.dart';
import '../../data/cooking_session_repository.dart';
import 'good_appetite_screen.dart';

class CleanupScreen extends ConsumerStatefulWidget {
  final CookingSession session;

  const CleanupScreen({super.key, required this.session});

  @override
  ConsumerState<CleanupScreen> createState() => _CleanupScreenState();
}

class _CleanupScreenState extends ConsumerState<CleanupScreen> {
  bool _isProcessing = false;
  
  // Храним количество к удалению в базовых единицах (int), но для UI используем double
  Map<String, int> _amountsToRemoveBase = {}; 
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    // Инициализируем количества из заблокированных ингредиентов
    for (final ing in widget.session.lockedIngredients) {
      if (!kAlwaysAvailableIngredients.contains(ing.normalizedName)) {
        // ing.amount предполагается уже в base units (см. startSession)
        _amountsToRemoveBase[ing.productId] = ing.amount.toInt();
        
        // Для UI конвертируем обратно в human-readable (кг/л), если нужно, 
        // но проще оставить как есть, если пользователь привык к цифрам из рецепта.
        // Здесь оставляем строковое представление исходного amount.
        _controllers[ing.productId] = TextEditingController(
          text: ing.amount.toString(), 
        );
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _confirmRemoval() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      // 1. Собираем список использованных ингредиентов для передачи в репозиторий
      final List<Map<String, dynamic>> usedIngredients = [];

      for (final entry in _amountsToRemoveBase.entries) {
        final productId = entry.key;
        final amountBase = entry.value;

        if (amountBase <= 0) continue;

        // Находим соответствующий ингредиент, чтобы взять normalizedName
        final ing = widget.session.lockedIngredients.firstWhere(
          (i) => i.productId == productId,
          orElse: () => throw Exception('Продукт не найден в сессии'),
        );

        usedIngredients.add({
          'normalizedName': ing.normalizedName,
          'amountBase': amountBase,
        });
      }

      // 2. Вызываем finishSession, который атомарно спишет продукты и удалит сессию
      await ref.read(cookingSessionRepositoryProvider).finishSession(
        widget.session.id,
        usedIngredients,
      );

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const GoodAppetiteScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
        );
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ingredients = widget.session.lockedIngredients
        .where((i) => !kAlwaysAvailableIngredients.contains(i.normalizedName))
        .toList();

    return WillPopScope(
      onWillPop: () async => false, // Блокируем выход назад во время обработки
      child: Scaffold(
        appBar: AppBar(
          title: Text('Очистка после "${widget.session.recipeTitle}"'),
          backgroundColor: AppTheme.primaryGreen,
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: _isProcessing ? null : () => Navigator.pop(context),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Укажите, сколько вы использовали:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              
              if (ingredients.isEmpty)
                const Center(child: Text('Нет продуктов для удаления', style: TextStyle(color: Colors.grey)))
              else
                ...ingredients.map((ing) {
                  final controller = _controllers[ing.productId];
                  
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      title: Text(ing.normalizedName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('Запланировано: ${ing.amount}'), // Здесь можно добавить единицы измерения
                      trailing: SizedBox(
                        width: 100,
                        child: TextField(
                          controller: controller,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          textAlign: TextAlign.right,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (v) {
                            // Конвертируем ввод пользователя обратно в base units для сохранения
                            // Предполагаем, что пользователь вводит в тех же единицах, что и рецепт
                            // Если нужны сложные конвертации, это нужно делать здесь
                            setState(() {
                              _amountsToRemoveBase[ing.productId] = (double.tryParse(v) ?? 0).toInt();
                            });
                          },
                        ),
                      ),
                    ),
                  );
                }).toList(),
                
              const SizedBox(height: 24),
              
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _confirmRemoval,
                  icon: _isProcessing
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Icon(Icons.delete_forever, color: Colors.white),
                  label: const Text('Подтвердить и завершить', style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.errorRed,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}