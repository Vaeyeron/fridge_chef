import 'package:flutter/material.dart';
import '../services/ingredient_service.dart';

class ProductInputData {
  final String name;
  final double amount;
  final String unit;
  final DateTime? expiryDate;

  ProductInputData({
    required this.name,
    required this.amount,
    required this.unit,
    this.expiryDate,
  });
}

class ProductInputForm extends StatefulWidget {
  final void Function(ProductInputData) onAdd;
  final FocusNode? focusNode;

  const ProductInputForm({
    super.key,
    required this.onAdd,
    this.focusNode, // ← значение по умолчанию
  }); // ← обязательно закрывающая скобка!

  @override
  State<ProductInputForm> createState() => _ProductInputFormState();
}

class _ProductInputFormState extends State<ProductInputForm> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  String _selectedUnit = 'шт';
  DateTime? _selectedDate;

  final List<String> _units = ['шт', 'г', 'кг', 'мл', 'л'];

  @override
  Widget build(BuildContext context) {
    // Получаем подсказки один раз за build
    final suggestions = _nameController.text.isNotEmpty
        ? IngredientService.getSuggestions(_nameController.text)
        : <String>[];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Поле НАЗВАНИЕ с автозаполнением
            TextField(
              controller: _nameController,
              focusNode: widget.focusNode,
              decoration: const InputDecoration(
                labelText: 'Продукт',
                hintText: 'Начните вводить (яйцо, молоко...)',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (text) {
                setState(() {}); // Обновляем подсказки
              },
              onSubmitted: (value) {
                _submitForm();
              },
            ),

            // Подсказки (только если есть текст и есть совпадения)
            if (_nameController.text.isNotEmpty && suggestions.isNotEmpty)
              SizedBox(
                height: 150,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemCount: suggestions.length,
                  itemBuilder: (context, index) {
                    final suggestion = suggestions[index];
                    return Container(
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.blue[50],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        title: Text(suggestion, style: const TextStyle(fontSize: 16)),
                        leading: const Icon(Icons.lightbulb_outline, color: Colors.blue),
                        onTap: () {
                          _nameController.text = suggestion;
                          FocusScope.of(context).unfocus();
                        },
                      ),
                    );
                  },
                ),
              )
            else if (_nameController.text.isNotEmpty && suggestions.isEmpty)
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  'Ничего не найдено',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
            // Если текст пуст — ничего не показываем

            const SizedBox(height: 12),

            // Количество
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _amountController,
                    decoration: const InputDecoration(
                      labelText: 'Количество',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onSubmitted: (_) => _submitForm(),
                  ),
                ),
                const SizedBox(width: 12),
                // Единица измерения
                DropdownButton<String>(
                  value: _selectedUnit,
                  items: _units.map((unit) {
                    return DropdownMenuItem(value: unit, child: Text(unit));
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedUnit = value;
                      });
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Срок годности
            Row(
              children: [
                const Text('Срок годности: '),
                TextButton.icon(
                  onPressed: _selectExpiryDate,
                  icon: const Icon(Icons.calendar_today),
                  label: Text(
                    _selectedDate == null
                        ? 'Выбрать дату'
                        : '${_selectedDate!.day}.${_selectedDate!.month}.${_selectedDate!.year}',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Кнопка "Добавить"
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _submitForm,
                child: const Text('Добавить продукт'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectExpiryDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
    );
    if (selected != null) {
      setState(() {
        _selectedDate = selected;
      });
    }
  }

  void _submitForm() {
    final name = _nameController.text.trim();
    final amountStr = _amountController.text.trim();

    if (name.isEmpty) return;
    final amount = double.tryParse(amountStr) ?? 1.0;

    widget.onAdd(
      ProductInputData(
        name: name,
        amount: amount,
        unit: _selectedUnit,
        expiryDate: _selectedDate,
      ),
    );

    // Очищаем форму
    _nameController.clear();
    _amountController.clear();
    _selectedDate = null;
    FocusScope.of(context).unfocus();
  }
}