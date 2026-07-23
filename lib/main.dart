import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart'; // Автоматически сгенерированный файл firebase_options.dart

// Импорты ваших экранов
import 'features/auth/presentation/screens/auth_screen.dart'; // Экран входа/регистрации
import 'features/products/presentation/screens/products_screen.dart'; // Главный экран продуктов
// import 'features/recipes/presentation/screens/recipes_screen.dart'; // Если есть экран рецептов

void main() async {
  // Гарантируем инициализацию виджетов перед асинхронными операциями
  WidgetsFlutterBinding.ensureInitialized();

  // Инициализация Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Fridge Chef',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.green,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'Roboto', // Или ваш шрифт
      ),
      // StreamBuilder слушает изменения состояния авторизации в реальном времени
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // 1. Пока Firebase проверяет состояние сессии (загрузка)
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          // 2. Если пользователь НЕ авторизован (null) -> Показываем экран входа
          if (snapshot.data == null) {
            return const AuthScreen();
          }

          // 3. Если пользователь авторизован -> Показываем главный экран
          // Здесь можно использовать BottomNavigationBar для переключения между Рецептами и Продуктами
          return const MainNavigationScreen();
        },
      ),
    );
  }
}

/// Экран с нижней навигацией (Продукты / Рецепты / Семья)
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 1; // По умолчанию открываем "Продукты" (индекс 1)

  static const List<Widget> _widgetOptions = <Widget>[
    // Text('Экран Рецептов'), // Замените на реальный экран, когда будет готов
    Placeholder(color: Colors.grey), 
    ProductsScreen(), // Экран Продуктов
    Placeholder(color: Colors.grey), // Экран Семьи
    Placeholder(color: Colors.grey), // Настройки
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: _widgetOptions.elementAt(_selectedIndex),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book),
            label: 'Рецепты',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_basket),
            label: 'Продукты',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.groups),
            label: 'Семья',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Настройки',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.green[700],
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
      ),
    );
  }
}