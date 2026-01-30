import 'package:flutter/material.dart';
import '../cooking_state.dart';
import 'cooking_complete_screen.dart';

class CookingStepsScreen extends StatefulWidget {
  final String recipeTitle;
  final List<String> steps;
  final List<Map<String, dynamic>> usedIngredients; // ← Теперь необязательный
  final int initialStep;

  const CookingStepsScreen({
    super.key,
    required this.recipeTitle,
    required this.steps,
    this.usedIngredients = const [], // ← ДЕФОЛТНЫЙ ПУСТОЙ СПИСОК
    this.initialStep = 0,
  });

  @override
  State<CookingStepsScreen> createState() => _CookingStepsScreenState();
}

class _CookingStepsScreenState extends State<CookingStepsScreen> with TickerProviderStateMixin {
  late int _currentStep;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _currentStep = widget.initialStep;
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    // Сохраняем состояние (прогресс)
    cookingManager.startCooking(
      CookingState(
        recipeId: '',
        recipeTitle: widget.recipeTitle,
        steps: widget.steps,
        currentStep: _currentStep,
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _confirmCancel() async {
    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Отменить приготовление?'),
        content: const Text('Вы уверены, что хотите прервать процесс приготовления?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Продолжить готовку'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Отменить', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (shouldCancel == true) {
      cookingManager.cancelCooking(); // Сбрасываем прогресс
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  void _nextStep() {
    if (_currentStep < widget.steps.length - 1) {
      setState(() {
        _currentStep++;
      });
      cookingManager.updateStep(_currentStep);
      _animationController.forward().then((_) => _animationController.reverse());
    }
  }

  void _finishCooking() {
    cookingManager.finishCooking();
    
    // Если есть ингредиенты — открываем экран завершения
    if (widget.usedIngredients.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CookingCompleteScreen(
            recipeTitle: widget.recipeTitle,
            usedIngredients: widget.usedIngredients,
          ),
        ),
      );
    } else {
      // Если ингредиенты не переданы — просто показываем поздравление
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          contentPadding: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, size: 60, color: Colors.green),
              const SizedBox(height: 16),
              const Text(
                'Приятного аппетита!',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Вы успешно приготовили ${widget.recipeTitle}!',
                style: const TextStyle(fontSize: 16, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
              child: const Text('Вернуться к рецептам', style: TextStyle(color: Colors.green)),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.recipeTitle),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            // Возвращаемся к вкладке "Рецепты"
            Navigator.popUntil(context, (route) => route.isFirst);
          },
          tooltip: 'Назад к рецептам',
        ),
        actions: [
          TextButton(
            onPressed: _confirmCancel,
            child: const Text('Отмена', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Прогресс-бар
            Container(
              height: 8,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(4),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final progress = (_currentStep + 1) / widget.steps.length;
                  final width = constraints.maxWidth * progress;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    width: width,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${_currentStep + 1} из ${widget.steps.length} шагов',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 32),

            // Текущий шаг
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, animation) {
                  return ScaleTransition(scale: animation, child: child);
                },
                child: Container(
                  key: ValueKey(_currentStep),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.orange.withOpacity(0.2), width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Шаг ${_currentStep + 1}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.steps[_currentStep],
                        style: const TextStyle(fontSize: 18, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Кнопки навигации
            Row(
              children: [
                // Кнопка "Назад" (только если не первый шаг)
                if (_currentStep > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _currentStep--;
                        });
                        cookingManager.updateStep(_currentStep);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange,
                        side: const BorderSide(color: Colors.orange),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('← Назад', style: TextStyle(fontSize: 14)),
                    ),
                  )
                else
                  const Expanded(child: SizedBox()), // Пустое пространство

                const SizedBox(width: 8),

                // Основная кнопка
                Expanded(
                  child: ElevatedButton(
                    onPressed: _currentStep == widget.steps.length - 1 ? _finishCooking : _nextStep,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 3,
                    ),
                    child: Text(
                      _currentStep == widget.steps.length - 1 ? 'Готово!' : 'К следующему шагу',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}