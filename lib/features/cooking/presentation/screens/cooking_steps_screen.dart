import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/cooking_session.dart';
import '../../data/cooking_session_repository.dart';
import 'cleanup_screen.dart';

class CookingStepsScreen extends ConsumerStatefulWidget {
  final CookingSession session;
  const CookingStepsScreen({super.key, required this.session});

  @override
  ConsumerState<CookingStepsScreen> createState() => _CookingStepsScreenState();
}

class _CookingStepsScreenState extends ConsumerState<CookingStepsScreen> {
  late int _currentStep;
  
  // Заглушка для шагов — в реальности загружать из рецепта через провайдер
  final List<String> _steps = [
    'Подготовьте все ингредиенты.',
    'Нарежьте картофель тонкими ломтиками.',
    'Обжарьте картофель на масле до золотистой корочки.',
    'Взбейте яйца с молоком и специями.',
    'Залейте картофель яичной смесью.',
    'Готовьте под крышкой на медленном огне 10 минут.'
  ];

  @override
  void initState() {
    super.initState();
    _currentStep = widget.session.currentStep;
    // ✅ ЗАЩИТА ОТ НЕКОРРЕКТНОГО НАЧАЛЬНОГО ШАГА
    if (_currentStep < 0) _currentStep = 0;
    if (_currentStep >= _steps.length) _currentStep = _steps.length - 1;
  }

  Future<void> _updateStep(int newStep) async {
    // ✅ ЗАЩИТА ОТ ВЫХОДА ЗА ГРАНИЦЫ
    if (newStep < 0 || newStep >= _steps.length) return;
    
    setState(() => _currentStep = newStep);
    await ref
        .read(cookingSessionRepositoryProvider)
        .updateStep(widget.session.id, newStep);
  }

  Future<void> _finishCooking() async {
    try {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CleanupScreen(session: widget.session),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ошибка при переходе к очистке')),
        );
      }
    }
  }

  Future<void> _cancelCooking() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Отменить приготовление?'),
        content: const Text('Прогресс будет потерян.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Продолжить'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRed),
            child: const Text('Отменить', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await ref
          .read(cookingSessionRepositoryProvider)
          .cancelSession(widget.session.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    // ✅ ДОПОЛНИТЕЛЬНАЯ ЗАЩИТА ПЕРЕД РЕНДЕРОМ
    if (_currentStep < 0) _currentStep = 0;
    if (_currentStep >= _steps.length) _currentStep = _steps.length - 1;

    final progress = (_currentStep + 1) / _steps.length;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.session.recipeTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.close), onPressed: _cancelCooking),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Прогресс бар
            Text(
              'Шаг ${_currentStep + 1} из ${_steps.length}',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey[200],
                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryGreen),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 40),

            // Карточка шага
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _steps[_currentStep], // ✅ Теперь безопасно
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w500, height: 1.4),
                    ),
                    const SizedBox(height: 32),
                    // Таймер (заглушка)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.timer_outlined, color: AppTheme.accentOrange, size: 28),
                        const SizedBox(width: 8),
                        Text(
                          '07:24',
                          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppTheme.accentOrange),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 40),

            // Кнопки навигации
            Row(
              children: [
                if (_currentStep > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _updateStep(_currentStep - 1),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.grey),
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      child: const Text('Назад', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                if (_currentStep > 0) const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () {
                      if (_currentStep < _steps.length - 1) {
                        _updateStep(_currentStep + 1);
                      } else {
                        _finishCooking();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    child: Text(
                      _currentStep < _steps.length - 1 ? 'Следующий шаг' : 'Завершить',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 20),
             // Мини-плеер внизу
             Container(
               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
               decoration: BoxDecoration(
                 color: Colors.grey[100],
                 borderRadius: BorderRadius.circular(16),
               ),
               child: Row(
                 children: [
                   const Icon(Icons.restaurant_menu, color: AppTheme.accentOrange),
                   const SizedBox(width: 12),
                   Text('${widget.session.recipeTitle} • шаг ${_currentStep + 1}', 
                        style: const TextStyle(fontWeight: FontWeight.w500)),
                 ],
               ),
             )
          ],
        ),
      ),
    );
  }
}