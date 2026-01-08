// lib/utils/unit_converter.dart

class UnitConverter {
  // Преобразует любую единицу в базовую (г или мл)
  static double convertToBase(double amount, String unit) {
    final lowerUnit = unit.toLowerCase().trim();

    // Для массы
    if (['г', 'грамм', 'gram', 'grams'].any(lowerUnit.contains)) {
      return amount;
    }
    if (['кг', 'килограмм', 'kilogram', 'kg'].any(lowerUnit.contains)) {
      return amount * 1000;
    }

    // Для объёма
    if (['мл', 'миллилитр', 'ml', 'milliliter'].any(lowerUnit.contains)) {
      return amount;
    }
    if (['л', 'литр', 'liter', 'l'].any(lowerUnit.contains)) {
      return amount * 1000;
    }

    // Для штук и прочего — возвращаем 0 (нельзя конвертировать)
    return 0;
  }

  // Определяет, относится ли единица к массе
  static bool isWeightUnit(String unit) {
    final lower = unit.toLowerCase();
    return ['г', 'грамм', 'кг', 'килограмм', 'gram', 'kg'].any(lower.contains);
  }

  // Определяет, относится ли единица к объёму
  static bool isVolumeUnit(String unit) {
    final lower = unit.toLowerCase();
    return ['мл', 'миллилитр', 'л', 'литр', 'ml', 'l'].any(lower.contains);
  }

  // Определяет, можно ли сравнивать две единицы
  static bool canCompare(String userUnit, String recipeUnit) {
    return (isWeightUnit(userUnit) && isWeightUnit(recipeUnit)) ||
           (isVolumeUnit(userUnit) && isVolumeUnit(recipeUnit)) ||
           (userUnit == recipeUnit); // например, "шт"
  }
}