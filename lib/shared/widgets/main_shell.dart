import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/products/presentation/screens/products_screen.dart';
import '../../features/recipes/presentation/screens/recipes_screen.dart';
import '../../features/family/presentation/screens/family_settings_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/cooking/presentation/providers/active_sessions_provider.dart';
import '../../features/cooking/presentation/widgets/mini_player.dart';
import '../../features/cooking/presentation/screens/cooking_steps_screen.dart';
// Импортируем баннер верификации
import '../../features/auth/presentation/widgets/email_verification_banner.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    RecipesScreen(),
    ProductsScreen(),
    FamilySettingsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    // Слушаем активные сессии приготовления
    final sessionsAsync = ref.watch(activeSessionsProvider);
    final sessions = sessionsAsync.valueOrNull ?? [];

    return Scaffold(
      // Верхняя часть: Баннер + Контент экрана
      body: Stack(
        children: [
          Column(
            children: [
              // 1. Баннер подтверждения email (появляется только если нужно)
              const EmailVerificationBanner(),
              
              // 2. Основной контент выбранной вкладки
              Expanded(
                child: _screens[_currentIndex],
              ),
            ],
          ),

          // 3. Мини-плееры активных готовок (поверх контента снизу)
          if (sessions.isNotEmpty)
            Positioned(
              left: 0,
              right: 0,
              bottom: kBottomNavigationBarHeight + 8, // Отступ над нижней панелью
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: sessions
                    .map((s) => MiniPlayer(
                          session: s,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CookingStepsScreen(session: s),
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ),
        ],
      ),

      // Нижняя навигационная панель
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.green, // Акцентный цвет
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book),
            label: 'Рецепты',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_basket),
            label: 'Продукты',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.family_restroom),
            label: 'Семья',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Настройки',
          ),
        ],
      ),
    );
  }
}