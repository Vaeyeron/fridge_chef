import 'package:flutter/material.dart';

class CategoryStyle {
  final String emoji;
  final Color backgroundColor;
  final Color textColor;

  const CategoryStyle({
    required this.emoji,
    required this.backgroundColor,
    required this.textColor,
  });
}

/// Справочник стилей для категорий (заглушки вместо фото)
const Map<String, CategoryStyle> kCategoryStyles = {
  'Молочные продукты': CategoryStyle(
    emoji: '🥛',
    backgroundColor: Color(0xFFE8F5E9), // Светло-зеленый
    textColor: Color(0xFF2E7D32),
  ),
  'Мясо и птица': CategoryStyle(
    emoji: '🥩',
    backgroundColor: Color(0xFFFFEBEE), // Светло-красный
    textColor: Color(0xFFC62828),
  ),
  'Овощи': CategoryStyle(
    emoji: '🥦',
    backgroundColor: Color(0xFFF1F8E9), // Светло-лайм
    textColor: Color(0xFF558B2F),
  ),
  'Фрукты': CategoryStyle(
    emoji: '🍎',
    backgroundColor: Color(0xFFFFF3E0), // Светло-оранжевый
    textColor: Color(0xFFEF6C00),
  ),
  'Яйца': CategoryStyle(
    emoji: '🥚',
    backgroundColor: Color(0xFFFFFBFE), // Почти белый
    textColor: Color(0xFF6A1B9A),
  ),
  'Рыба и морепродукты': CategoryStyle(
    emoji: '🐟',
    backgroundColor: Color(0xFFE3F2FD), // Светло-синий
    textColor: Color(0xFF1565C0),
  ),
  // Дефолтный стиль
  'default': CategoryStyle(
    emoji: '',
    backgroundColor: Color(0xFFEEEEEE), // ✅ Константный светло-серый
    textColor: Color(0xFF616161),       // ✅ Константный темно-серый
  ),
};

CategoryStyle getCategoryStyle(String? category) {
  if (category == null || !kCategoryStyles.containsKey(category)) {
    return kCategoryStyles['default']!;
  }
  return kCategoryStyles[category]!;
}