import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class GoodAppetiteScreen extends StatelessWidget {
  const GoodAppetiteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.restaurant, size: 80, color: AppTheme.accentOrange),
            const SizedBox(height: 24),
            const Text(
              'Приятного аппетита!',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen),
            ),
            const SizedBox(height: 16),
            const Text(
              'Блюдо успешно приготовлено',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentOrange,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Вернуться к рецептам', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}