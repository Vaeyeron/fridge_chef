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
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _brandController = TextEditingController();
  final TextEditingController _expiryDateController = TextEditingController();
  
  String _unit = 'шт';
  DateTime? _selectedExpiryDate;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Добавить продукт'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Название продукта
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Название продукта *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Бренд (опционально)
            TextField(
              controller: _brandController,
              decoration: InputDecoration(
                labelText: 'Бренд (опционально)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Количество
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _amountController,
                    decoration: InputDecoration(
                      labelText: 'Количество *',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
                const SizedBox(width: 16),
                // Указываем фиксированную ширину для выпадающего списка
                SizedBox(
                  width: 80, // ← КЛЮЧЕВАЯ СТРОКА
                  child: DropdownButtonFormField<String>(
                    value: _unit,
                    items: const [
                      DropdownMenuItem(value: 'кг', child: Text('кг')),
                      DropdownMenuItem(value: 'л', child: Text('л')),
                      DropdownMenuItem(value: 'шт', child: Text('шт')),
                    ],
                    onChanged: (value) => setState(() => _unit = value!),
                    decoration: InputDecoration(
                      labelText: 'Единица',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Срок годности
            TextField(
              controller: _expiryDateController,
              decoration: InputDecoration(
                labelText: 'Срок годности (дд.мм.гггг)',
                border: OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.calendar_today),
                  onPressed: _selectExpiryDate,
                ),
              ),
              readOnly: true,
            ),
            const SizedBox(height: 24),

            // Кнопка сохранения
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveProduct,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Сохранить продукт', style: TextStyle(fontSize: 16)),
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
      firstDate: DateTime.now(), // Запрет дат раньше сегодня
      lastDate: DateTime(2030),
    );
    
    if (picked != null) {
      setState(() {
        _selectedExpiryDate = picked;
        _expiryDateController.text = '${picked.day}.${picked.month}.${picked.year}';
      });
    }
  }

  Future<void> _saveProduct() async {
    if (_nameController.text.trim().isEmpty || 
        _amountController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполните обязательные поля')),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите корректное количество (> 0)')),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final baseName = _nameController.text.trim();
      final fullName = _brandController.text.trim().isNotEmpty
          ? '${baseName} ${_brandController.text.trim()}'
          : baseName;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('products')
          .add({
        'base_name': baseName,
        'full_name': fullName,
        'amount': amount,
        'unit': _unit,
        'expiry_date': _selectedExpiryDate != null 
            ? Timestamp.fromDate(_selectedExpiryDate!) 
            : null,
        'created_at': FieldValue.serverTimestamp(),
      });

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ошибка при сохранении')),
      );
    }
  }
}