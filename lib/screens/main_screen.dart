import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'all_recipes_screen.dart';
import 'all_products_screen.dart';
import 'settings_screen.dart'; // ← ДОБАВЛЕНО

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  
  final List<Widget> _screens = [
    const AllRecipesScreen(),
    const AllProductsScreen(),
    const SettingsScreen(), // ← ДОБАВЛЕНО
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.restaurant),
            label: 'Рецепты',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2),
            label: 'Продукты',
          ),
          BottomNavigationBarItem( // ← ДОБАВЛЕНО
            icon: Icon(Icons.settings),
            label: 'Настройки',
          ),
        ],
      ),
    );
  }
}