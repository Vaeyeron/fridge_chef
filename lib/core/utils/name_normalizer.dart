/// Нормализация названий продуктов для матчинга с рецептами
class NameNormalizer {
  static const Map<String, String> _synonyms = {
    'яйца': 'яйцо',
    'помидоры': 'помидор',
    'огурцы': 'огурец',
    'картошка': 'картофель',
    'морковка': 'морковь',
    'луковица': 'лук',
    'апельсины': 'апельсин',
    'лимоны': 'лимон',
  };

  static String normalize(String input) {
    final lower = input.toLowerCase().trim();
    return _synonyms[lower] ?? lower;
  }
}