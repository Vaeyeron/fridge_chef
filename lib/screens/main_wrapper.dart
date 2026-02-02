import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_screen.dart';
import 'main_screen.dart';
import 'cooking_steps_screen.dart';
import '../cooking_state.dart';

class MainWrapper extends StatelessWidget {
  const MainWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: Colors.green)),
          );
        }
        
        final user = snapshot.data;
        final screen = user == null ? const AuthScreen() : const MainScreen();
        
        return ValueListenableBuilder<List<CookingState>>(
          valueListenable: cookingManager,
          builder: (context, activeSessions, child) {
            return Stack(
              children: [
                // Основной экран
                child!,
                
                // Мини-плееры для всех активных сессий
                ..._buildMiniPlayers(context, activeSessions),
              ],
            );
          },
          child: screen,
        );
      },
    );
  }

  List<Widget> _buildMiniPlayers(BuildContext context, List<CookingState> sessions) {
    if (sessions.isEmpty) return [];
    
    // Создаём мини-плееры с вертикальным стеком
    return sessions.asMap().entries.map((entry) {
      final index = entry.key;
      final session = entry.value;
      
      return Positioned(
        bottom: kBottomNavigationBarHeight + 8 + (index * 60), // 60px высота каждого плеера
        left: 0,
        right: 0,
        child: _buildMiniPlayer(context, session),
      );
    }).toList();
  }

  Widget _buildMiniPlayer(BuildContext context, CookingState state) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CookingStepsScreen(
                recipeId: state.recipeId,
                recipeTitle: state.recipeTitle,
                steps: state.steps,
                usedIngredients: state.usedIngredients,
                initialStep: state.currentStep,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.recipeTitle,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Шаг ${state.currentStep + 1} из ${state.steps.length}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CookingStepsScreen(
                        recipeId: state.recipeId,
                        recipeTitle: state.recipeTitle,
                        steps: state.steps,
                        usedIngredients: state.usedIngredients,
                        initialStep: state.currentStep,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Продолжить', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}