import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'screens/auth_screen.dart';
import 'screens/main_wrapper.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  
  // Загрузить рецепты в облако при старте
  await _loadRecipesToCloud();
  
  runApp(const MyApp());
}

Future<void> _loadRecipesToCloud() async {
  final firestore = FirebaseFirestore.instance;
  
  // Проверить, есть ли рецепты в облаке
  final snapshot = await firestore.collection('recipes').limit(1).get();
  if (snapshot.docs.isNotEmpty) return; // Уже есть
  
  // Загрузить из JSON в облако
  final jsonString = await rootBundle.loadString('assets/data/recipes.json');
  final List<dynamic> recipesJson = json.decode(jsonString);
  
  for (final recipe in recipesJson) {
    // Безопасное извлечение ingredients
    final ingredients = <Map<String, dynamic>>[];
    final detailedIngredients = recipe['detailed_ingredients'];
    
    if (detailedIngredients is List) {
      for (var item in detailedIngredients) {
        if (item is Map<String, dynamic>) {
          ingredients.add({
            'name': item['name'] ?? '',
            'amount': item['amount'] ?? 0.0,
            'unit': item['unit'] ?? 'шт',
          });
        }
      }
    }

    await firestore.collection('recipes').add({
      'title': recipe['title'],
      'category': recipe['category'],
      'difficulty': recipe['difficulty'],
      'cuisine': recipe['cuisine'],
      'calories': recipe['calories'],
      'ingredients': recipe['ingredients'], // ← массив строк
      'detailed_ingredients': recipe['detailed_ingredients'],  // ← массив объектов
      'instructions': recipe['instructions'],
      'total_time_min': recipe['total_time_min'],
      'prep_time_min': recipe['prep_time_min'],
      'cook_time_min': recipe['cook_time_min'],
      'servings': recipe['servings'],
      'equipment': recipe['equipment'],
      'image_url': recipe['image_url'],
    });
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FridgeChef',
      theme: ThemeData(
        fontFamily: 'NotoSans', // ← ДОБАВЛЕНО
        primarySwatch: Colors.green,
      ),
      home: const MainWrapper(),
      debugShowCheckedModeBanner: false,
    );
  }
}
