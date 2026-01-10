// lib/main.dart

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'services/recipe_service.dart';
import 'services/product_service.dart';
import 'screens/all_products_screen.dart';
import 'screens/recipe_search_screen.dart';
import 'utils/ingredient_normalizer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await RecipeService.loadRecipes();
  await ProductService.loadProducts();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    print('🔍 Мои продукты:');
    for (final p in ProductService.products) {
      final normalized = IngredientNormalizer.normalize(p.name);
      print('  - ${p.name} → normalized: $normalized');
    }

    print('✅ Always available:');
    for (final ing in RecipeService.alwaysAvailableIngredients) {
      final normalized = IngredientNormalizer.normalize(ing);
      print('  - $ing → normalized: $normalized');
    }
    return MaterialApp(
      title: 'FridgeChef',
      theme: ThemeData(
        primarySwatch: Colors.orange,
        fontFamily: 'Roboto',
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ru')],
      home: const HomeScreen(),
      routes: {
        '/recipes': (context) => const RecipeSearchScreen(),
        '/products': (context) => const AllProductsScreen(),
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  static final List<Widget> _widgetOptions = <Widget>[
    const RecipeSearchScreen(),
    const AllProductsScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ✅ УБРАЛИ AppBar — теперь его нет совсем
      body: _widgetOptions.elementAt(_selectedIndex),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.restaurant_menu),
            label: 'Рецепты',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory),
            label: 'Ваши продукты',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.orange,
        onTap: _onItemTapped,
      ),
    );
  }
}