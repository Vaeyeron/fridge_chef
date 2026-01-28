import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProductInputForm extends StatefulWidget {
  const ProductInputForm({super.key});

  @override
  State<ProductInputForm> createState() => _ProductInputFormState();
}

class _ProductInputFormState extends State<ProductInputForm> {
  final _formKey = GlobalKey<FormState>();
  String _fullName = '';
  String _amountText = '';
  String _unit = '';
  DateTime? _expiryDate;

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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Добавить продукт'),
        backgroundColor: Colors.green, // ← ЗЕЛЁНАЯ ТЕМА
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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

                const SizedBox(height: 24),

                Center(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      if (_formKey.currentState!.validate()) {
                        _formKey.currentState!.save();

                        final amount = double.parse(_amountText);

                        final productData = {
                          'name': _fullName,
                          'amount': amount,
                          'unit': _unit,
                          if (_expiryDate != null) 'expiry_date': Timestamp.fromDate(_expiryDate!),
                        };

                        await FirebaseFirestore.instance
                            .collection('users')
                            .doc(FirebaseAuth.instance.currentUser!.uid)
                            .collection('products')
                            .add(productData);

                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Продукт добавлен!')),
                          );
                          Navigator.pop(context); // Возврат к списку
                        }
                      }
                    },
                    icon: const Icon(Icons.add, color: Colors.white),
                    label: const Text('Добавить продукт', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green, // ← ЗЕЛЁНАЯ КНОПКА
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}