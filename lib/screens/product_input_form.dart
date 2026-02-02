import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProductInputForm extends StatefulWidget {
  const ProductInputForm({super.key});

  @override
  State<ProductInputForm> createState() => _ProductInputFormState();
}

class _ProductInputFormState extends State<ProductInputForm> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _brandController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  
  String _selectedUnit = 'шт';
  DateTime? _selectedExpiryDate;

  final List<String> _units = ['кг', 'л', 'шт'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Добавить продукт'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Название продукта *',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                hintText: 'Например: яйца, молоко, мука',
              ),
              onChanged: (value) {
                if (value.trim().isNotEmpty) {
                  final baseName = _normalizeProductName(value);
                }
              },
            ),
            
            const SizedBox(height: 16),
            
            TextField(
              controller: _brandController,
              decoration: InputDecoration(
                labelText: 'Бренд (опционально)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                hintText: 'Например: Домик в деревне, EcoNiva',
              ),
            ),
            
            const SizedBox(height: 16),

            TextField(
              controller: _amountController,
              decoration: InputDecoration(
                labelText: 'Количество *',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                hintText: 'Введите количество',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: _selectedUnit,
              items: _units.map((unit) => DropdownMenuItem(value: unit, child: Text(unit))).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedUnit = value);
                }
              },
              decoration: InputDecoration(
                labelText: 'Единица измерения *',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                const Text('Срок годности: '),
                TextButton(
                  onPressed: _selectExpiryDate,
                  child: Text(
                    _selectedExpiryDate == null 
                        ? 'Выберите дату' 
                        : '${_selectedExpiryDate!.day}.${_selectedExpiryDate!.month}.${_selectedExpiryDate!.year}',
                    style: const TextStyle(color: Colors.green),
                  ),
                ),
              ],
            ),

            const Spacer(),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Добавить продукт', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectExpiryDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
    );
    
    if (picked != null && picked != _selectedExpiryDate) {
      setState(() => _selectedExpiryDate = picked);
    }
  }

  Future<void> _submitForm() async {
    final name = _nameController.text.trim();
    final brand = _brandController.text.trim();
    final amountText = _amountController.text.trim();
    
    if (name.isEmpty || amountText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполните все обязательные поля')),
      );
      return;
    }
    
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите корректное количество (> 0)')),
      );
      return;
    }
    
    if (_selectedExpiryDate != null && _selectedExpiryDate!.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Срок годности не может быть в прошлом')),
      );
      return;
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      
      String fullName;
      if (brand.isNotEmpty) {
        fullName = '$name $brand';
      } else {
        fullName = name;
      }
      
      final baseName = _normalizeProductName(name);
      
      // Получаем family_code пользователя
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
          
      final familyCode = userDoc.data()?['family_code'] as String?;

      if (familyCode != null) {
        // Сохраняем в семейную коллекцию
        await FirebaseFirestore.instance
            .collection('families')
            .doc(familyCode)
            .collection('products')
            .add({
          'full_name': fullName,
          'base_name': baseName,
          'amount': amount,
          'unit': _selectedUnit,
          'expiry_date': _selectedExpiryDate != null ? Timestamp.fromDate(_selectedExpiryDate!) : null,
          'created_by': user.uid,
          'created_at': FieldValue.serverTimestamp(),
        });
      } else {
        // Сохраняем в личную коллекцию
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('products')
            .add({
          'full_name': fullName,
          'base_name': baseName,
          'amount': amount,
          'unit': _selectedUnit,
          'expiry_date': _selectedExpiryDate != null ? Timestamp.fromDate(_selectedExpiryDate!) : null,
          'created_at': FieldValue.serverTimestamp(),
        });
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Продукт добавлен!')),
      );
      
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ошибка при добавлении продукта')),
      );
    }
  }

  String _normalizeProductName(String name) {
    final lower = name.toLowerCase().trim();
    
    final words = lower.split(RegExp(r'\s+'));
    
    if (lower.contains('джем') || 
        lower.contains('варенье') || 
        lower.contains('конфитюр') ||
        lower.contains('мёд') ||
        lower.contains('соус') ||
        lower.contains('кетчуп') ||
        lower.contains('майонез') ||
        lower.contains('горчица') ||
        lower.contains('паста')) {
      return lower;
    }
    
    if (words.any((word) => word.startsWith('яйц'))) {
      return 'яйцо';
    }
    
    if (words.contains('молоко') || 
        words.contains('молок') ||
        (words.length == 1 && lower.contains('молок'))) {
      return 'молоко';
    }
    
    if (words.any((word) => ['мука', 'муку'].contains(word))) {
      return 'мука';
    }
    
    if (words.any((word) => word.startsWith('рис'))) {
      return 'рис';
    }
    
    if (words.any((word) => word.startsWith('гречк'))) {
      return 'гречка';
    }
    
    if (words.any((word) => 
        word.startsWith('макарон') || 
        word.startsWith('вермишель') || 
        word.startsWith('спагетти') ||
        word.startsWith('лапша'))) {
      return 'макароны';
    }
    
    if (words.any((word) => word.startsWith('сахар'))) {
      return 'сахар';
    }
    
    if (words.any((word) => word.startsWith('соль'))) {
      return 'соль';
    }
    
    if (words.any((word) => word.startsWith('масло'))) {
      if (lower.contains('сливочн')) return 'сливочное масло';
      if (lower.contains('растительн') || lower.contains('подсолнечн') || 
          lower.contains('оливков') || lower.contains('кукурузн') || 
          lower.contains('кокосов') || lower.contains('льнян')) {
        return 'растительное масло';
      }
      return 'масло';
    }
    
    if (words.any((word) => word.startsWith('уксус'))) {
      return 'уксус';
    }
    
    if (words.any((word) => word.startsWith('перец'))) {
      if (lower.contains('черн')) return 'черный перец';
      return 'перец';
    }
    
    if (words.any((word) => word.startsWith('сода'))) {
      return 'сода';
    }
    if (words.any((word) => word.contains('разрыхлител'))) {
      return 'разрыхлитель';
    }
    if (words.any((word) => word.contains('ванилин') || word.contains('ваниль'))) {
      return 'ванильный сахар';
    }
    
    if (words.contains('картофель') || words.contains('картошка') || words.contains('картошк')) {
      return 'картофель';
    }
    if (words.contains('морковь') || words.contains('морковк')) {
      return 'морковь';
    }
    if (words.contains('лук')) {
      return 'лук';
    }
    if (words.contains('чеснок')) {
      return 'чеснок';
    }
    if (words.contains('яблоко') || words.contains('яблок')) {
      return 'яблоко';
    }
    if (words.contains('банан') || words.contains('бананы')) {
      return 'банан';
    }
    if (words.contains('апельсин') || words.contains('апельсины')) {
      return 'апельсин';
    }
    
    return lower;
  }
}