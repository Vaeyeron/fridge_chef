// lib/screens/product_input_form.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/product.dart';
import '../services/product_service.dart';

class ProductInputForm extends StatefulWidget {
  final Future<void> Function(Product product)? onProductAdded;

  const ProductInputForm({super.key, this.onProductAdded});

  @override
  State<ProductInputForm> createState() => _ProductInputFormState();
}

class _ProductInputFormState extends State<ProductInputForm> {
  final _formKey = GlobalKey<FormState>();
  String _fullName = '';
  String _amountText = '';
  String _unit = ''; // ← выбранная единица
  DateTime? _expiryDate;
  String _category = '';

  // Только нужные единицы измерения
  static const List<String> _units = ['шт', 'г', 'кг', 'мл', 'л'];

  void _selectExpiryDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null && picked != _expiryDate) {
      setState(() {
        _expiryDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Название продукта
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Название продукта *',
                  hintText: 'Например: молоко Домик в деревне',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Введите название продукта';
                  }
                  return null;
                },
                onSaved: (value) => _fullName = value!.trim(),
                onChanged: (value) => _fullName = value.trim(),
              ),
              const SizedBox(height: 16),

              // Количество
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Количество *',
                  hintText: '1.5, 500, 2 и т.д.',
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Введите количество';
                  }
                  final num = double.tryParse(value);
                  if (num == null || num <= 0) {
                    return 'Количество должно быть больше 0';
                  }
                  return null;
                },
                onSaved: (value) => _amountText = value!,
                onChanged: (value) => _amountText = value,
              ),
              const SizedBox(height: 16),

              // Единица измерения — только 5 вариантов
              DropdownButtonFormField<String>(
                value: _unit.isEmpty ? null : _unit,
                hint: const Text('Выберите единицу измерения'),
                items: _units
                    .map((unit) => DropdownMenuItem(value: unit, child: Text(unit)))
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _unit = value ?? '';
                  });
                },
                validator: (value) {
                  if (_unit.isEmpty) {
                    return 'Выберите единицу измерения';
                  }
                  return null;
                },
                decoration: const InputDecoration(labelText: 'Единица измерения *'),
              ),
              const SizedBox(height: 16),

              // Срок годности
              ListTile(
                title: const Text('Срок годности'),
                subtitle: _expiryDate == null
                    ? const Text('Не указан')
                    : Text('До ${DateFormat('dd.MM.yyyy').format(_expiryDate!)}'),
                trailing: IconButton(
                  icon: const Icon(Icons.calendar_today),
                  onPressed: () => _selectExpiryDate(context),
                ),
                onTap: () => _selectExpiryDate(context),
              ),

              // Категория
              DropdownButtonFormField<String>(
                value: _category.isEmpty ? null : _category,
                hint: const Text('Выберите категорию (опционально)'),
                items: ['', ...ProductService.allFoodItems]
                    .map((cat) => cat.isEmpty
                        ? const DropdownMenuItem(value: '', child: Text('Авто'))
                        : DropdownMenuItem(value: cat, child: Text(cat)))
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _category = value ?? '';
                  });
                },
                decoration: const InputDecoration(labelText: 'Категория'),
              ),
              const SizedBox(height: 24),

              // Кнопка добавить
              // Кнопка добавить — ЗЕЛЁНАЯ
              Center(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      _formKey.currentState!.save();

                      final amount = double.parse(_amountText);

                      final product = Product.fromFullName(
                        fullName: _fullName,
                        amount: amount,
                        unit: _unit,
                        expiryDate: _expiryDate,
                        category: _category.isEmpty ? null : _category,
                      );

                      if (widget.onProductAdded != null) {
                        await widget.onProductAdded!(product);
                      } else {
                        await ProductService.addProduct(product);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Продукт добавлен!')),
                          );
                          // Очистка формы
                          _formKey.currentState!.reset();
                          setState(() {
                            _fullName = '';
                            _amountText = '';
                            _unit = '';
                            _expiryDate = null;
                            _category = '';
                          });
                        }
                      }
                    }
                  },
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: const Text('Добавить продукт', style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green, // ← ЗЕЛЁНЫЙ цвет
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}