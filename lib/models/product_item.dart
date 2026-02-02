import 'package:cloud_firestore/cloud_firestore.dart';

class ProductItem {
  final String id;
  final String fullName;
  final String baseName;
  final double amount;
  final String unit;
  final DateTime? expiryDate;

  ProductItem({
    required this.id,
    required this.fullName,
    required this.baseName,
    required this.amount,
    required this.unit,
    this.expiryDate,
  });

  bool get isExpired {
    if (expiryDate == null) return false;
    return expiryDate!.isBefore(DateTime.now());
  }

  // ДОБАВЛЕННЫЙ МЕТОД для отображения информации о сроке годности
  String get expiryInfo {
    if (expiryDate == null) return '';
    
    final diff = expiryDate!.difference(DateTime.now()).inDays;
    if (diff < 0) {
      return ' (просрочен ${(-diff).toString()} дн.)';
    } else if (diff == 0) {
      return ' (истекает сегодня)';
    } else if (diff <= 7) {
      return ' (осталось $diff дн.)';
    }
    return '';
  }

  factory ProductItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final fullName = data['full_name'] as String? ?? 'Без названия';
    final baseName = data['base_name'] as String? ?? fullName;
    final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
    final unit = data['unit'] as String? ?? 'шт';
    final expiryDate = (data['expiry_date'] as Timestamp?)?.toDate();

    return ProductItem(
      id: doc.id,
      fullName: fullName,
      baseName: baseName,
      amount: amount,
      unit: unit,
      expiryDate: expiryDate,
    );
  }
}