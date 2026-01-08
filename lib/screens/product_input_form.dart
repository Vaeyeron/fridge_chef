// lib/screens/product_input_form.dart

import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/product_service.dart';

class ProductInputForm extends StatefulWidget {
  final Function(Product) onProductAdded;

  const ProductInputForm({
    super.key,
    required this.onProductAdded,
  });

  @override
  State<ProductInputForm> createState() => _ProductInputFormState();
}

class _ProductInputFormState extends State<ProductInputForm> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _brandController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _unitController = TextEditingController();
  DateTime? _selectedExpiryDate;

  // Фокус-ноды для управления
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _brandFocus = FocusNode();
  final FocusNode _amountFocus = FocusNode();
  final FocusNode _unitFocus = FocusNode();
  final FocusNode _expiryFocus = FocusNode();

  // Подсказки
  List<String> get _suggestions {
    if (_nameController.text.isEmpty) return [];
    return ProductService.allFoodItems
        .where((item) => item.toLowerCase().contains(_nameController.text.toLowerCase()))
        .take(5)
        .toList();
  }

  String get _displayName {
    final name = _nameController.text.trim();
    final brand = _brandController.text.trim();
    if (brand.isNotEmpty) {
      return '$name $brand';
    }
    return name;
  }

  String get _category {
    return Product.detectCategory(_nameController.text);
  }

  @override
  void initState() {
    super.initState();

    // Скрываем подсказки при потере фокуса
    _nameFocus.addListener(() {
      if (!_nameFocus.hasFocus) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _amountController.dispose();
    _unitController.dispose();
    _nameFocus.dispose();
    _brandFocus.dispose();
    _amountFocus.dispose();
    _unitFocus.dispose();
    _expiryFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Card(
        child: SingleChildScrollView( // ✅ ОБЕРНУЛИ В Scrollable
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Добавьте продукт', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),

              // Поле "Продукт" с подсказками
              TextField(
                controller: _nameController,
                focusNode: _nameFocus,
                decoration: InputDecoration(
                  labelText: 'Продукт',
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Начните вводить (яйцо, молоко...)',
                ),
                onChanged: (_) => setState(() {}),
              ),

              // Подсказки — только если фокус на названии и есть текст
              if (_nameFocus.hasFocus && _suggestions.isNotEmpty)
                SizedBox(
                  height: 100,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _suggestions.length,
                    itemBuilder: (context, index) {
                      final item = _suggestions[index];
                      return ListTile(
                        title: Text(item),
                        tileColor: Colors.grey[100],
                        onTap: () {
                          _nameController.text = item;
                          _nameController.selection = TextSelection.collapsed(offset: item.length);
                          FocusScope.of(context).requestFocus(_brandFocus);
                        },
                      );
                    },
                  ),
                ),

              const SizedBox(height: 16),

              // Поле "Бренд"
              TextField(
                controller: _brandController,
                focusNode: _brandFocus,
                decoration: const InputDecoration(
                  labelText: 'Бренд (опционально)',
                  hintText: 'EcoNiva, President, Мираторг...',
                ),
                onSubmitted: (_) => FocusScope.of(context).requestFocus(_amountFocus),
              ),

              const SizedBox(height: 16),

              // Категория
              Text(
                'Категория: $_category',
                style: const TextStyle(color: Colors.grey, fontSize: 14),
              ),

              const SizedBox(height: 16),

              // Количество + единица
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _amountController,
                      focusNode: _amountFocus,
                      decoration: const InputDecoration(
                        labelText: 'Количество',
                        hintText: '1',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onSubmitted: (_) => FocusScope.of(context).requestFocus(_unitFocus),
                    ),
                  ),
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    value: _unitController.text.isNotEmpty ? _unitController.text : 'шт',
                    items: ['шт', 'г', 'мл', 'кг', 'л', 'упак.', 'пачка'].map((unit) {
                      return DropdownMenuItem<String>(
                        value: unit,
                        child: Text(unit),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _unitController.text = value ?? 'шт';
                      });
                    },
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Срок годности
              Row(
                children: [
                  const Text('Срок годности:'),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setState(() {
                          _selectedExpiryDate = picked;
                        });
                      }
                    },
                    child: Text(
                      _selectedExpiryDate == null
                          ? 'Выбрать дату'
                          : '${_selectedExpiryDate!.day}.${_selectedExpiryDate!.month}.${_selectedExpiryDate!.year}',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Кнопка "Добавить продукт"
              ElevatedButton(
                onPressed: () {
                  if (_nameController.text.isEmpty) return;

                  final product = Product(
                    name: _displayName,
                    amount: double.tryParse(_amountController.text) ?? 1.0,
                    unit: _unitController.text.isNotEmpty ? _unitController.text : 'шт',
                    expiryDate: _selectedExpiryDate,
                  );

                  widget.onProductAdded(product);

                  // Очистка формы
                  _nameController.clear();
                  _brandController.clear();
                  _amountController.clear();
                  _unitController.text = 'шт';
                  _selectedExpiryDate = null;
                  setState(() {});

                  // Переводим фокус обратно на название
                  FocusScope.of(context).requestFocus(_nameFocus);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
                child: const Text('Добавить продукт', style: TextStyle(fontSize: 18)),
              ),

              const SizedBox(height: 24), // Добавляем отступ внизу, чтобы кнопка не уезжала
            ],
          ),
        ),
      ),
    );
  }
}