// lib/screens/cooking_complete_screen.dart

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

class CookingCompleteScreen extends StatelessWidget {
  final dynamic recipe; // может быть Recipe или Map

  const CookingCompleteScreen({super.key, required this.recipe});

  @override
  Widget build(BuildContext context) {
    final title = recipe is Map ? recipe['title'] : recipe.title;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 80),
              const SizedBox(height: 24),
              const Text(
                'Приятного аппетита!',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Вы успешно приготовили:\n$title',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, color: Colors.grey),
              ),
              const SizedBox(height: 32),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Вернуться к рецептам'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => Share.share('Я приготовил(а) "$title" с помощью FridgeChef!'),
                    icon: const Icon(Icons.share),
                    label: const Text('Поделиться'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}