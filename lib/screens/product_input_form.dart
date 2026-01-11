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
  late String _fullName;
  late double _amount;
  late String _unit;
  DateTime? _expiryDate;
  String _category = '';

  // Инициализация значений по умолчанию
  @override
  void initState() {
    super.initState();
    _fullName = '';
    _amount = 1.0;
    _unit = 'шт';
    _expiryDate = null;
    _category = '';
  }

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
              // Полное название (с брендом)
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Название продукта *',
                  hintText: 'Например: молоко Домик в деревне, яйца Село',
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
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Количество *',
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
                      onSaved: (value) => _amount = double.parse(value!),
                      onChanged: (value) {
                        final num = double.tryParse(value);
                        if (num != null) _amount = num;
                      },
                      initialValue: '1',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Единица измерения *',
                        hintText: 'г, мл, шт, л и т.д.',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Введите единицу измерения';
                        }
                        return null;
                      },
                      onSaved: (value) => _unit = value!.trim(),
                      onChanged: (value) => _unit = value.trim(),
                      initialValue: 'шт',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Срок годности (опционально)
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

              // Категория (авто + ручной выбор)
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
              Center(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      _formKey.currentState!.save();

                      final product = Product.fromFullName(
                        fullName: _fullName,
                        amount: _amount,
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
                            _amount = 1.0;
                            _unit = 'шт';
                            _expiryDate = null;
                            _category = '';
                          });
                        }
                      }
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Добавить продукт'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}