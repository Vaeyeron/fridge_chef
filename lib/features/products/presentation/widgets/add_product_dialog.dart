import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/product_reference.dart';
import '../../domain/product.dart';
import '../../data/product_repository.dart';

class AddProductDialog extends ConsumerStatefulWidget {
  const AddProductDialog({super.key});

  @override
  ConsumerState<AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends ConsumerState<AddProductDialog> {
  final _nameController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _brandController = TextEditingController();

  List<ReferenceProduct> _suggestions = [];
  ReferenceProduct? _selectedRefProduct;
  
  String? _category;
  ProductUnit _unit = ProductUnit.kg;
  DateTime? _expirationDate;
  
  bool _isCustomCategory = false;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _nameController.removeListener(_onNameChanged);
    _nameController.dispose();
    _quantityController.dispose();
    _brandController.dispose();
    super.dispose();
  }

  void _onNameChanged() {
    setState(() {
      _selectedRefProduct = null;
      _isCustomCategory = false;
    });
    
    final query = _nameController.text.trim();
    if (query.length > 1) {
      final results = searchReferenceProducts(query);
      setState(() => _suggestions = results);
    } else {
      setState(() => _suggestions = []);
    }
  }

  void _selectSuggestion(ReferenceProduct product) {
    setState(() {
      _selectedRefProduct = product;
      _nameController.text = product.name;
      _category = product.category;
      _unit = product.unit;
      _suggestions = [];
      _expirationDate = DateTime.now().add(Duration(days: product.defaultShelfLifeDays));
    });
  }

  void _setExpirationOffset(int days) {
    setState(() => _expirationDate = DateTime.now().add(Duration(days: days)));
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _expirationDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (date != null) setState(() => _expirationDate = date);
  }

  bool get _isValid {
    return _nameController.text.isNotEmpty &&
        (_category != null || _isCustomCategory) &&
        _expirationDate != null &&
        (double.tryParse(_quantityController.text) ?? 0) > 0;
  }

  Future<void> _saveProduct() async {
    if (!_isValid) return;

    // ✅ КОНВЕРТАЦИЯ В BASE UNITS (г/мл/шт)
    final inputQuantity = double.parse(_quantityController.text);
    final quantityBase = (inputQuantity * _unit.baseMultiplier).round();

    final normalizedName = _selectedRefProduct?.normalizedName ?? 
                           _nameController.text.toLowerCase().trim();

    final newProduct = Product(
      id: '',
      name: _nameController.text.trim(),
      normalizedName: normalizedName,
      quantityBase: quantityBase, // ✅ Сохраняем целое число
      unit: _unit,
      expirationDate: _expirationDate!,
      brand: _brandController.text.trim().isEmpty ? null : _brandController.text.trim(),
      categoryId: _category,
      addedAt: DateTime.now(),
    );

    try {
      await ref.read(productRepositoryProvider).addProduct(newProduct);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка сохранения: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Добавить продукт',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 24),

          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: 'Название',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              hintText: 'Например: Помидоры',
              filled: true,
              fillColor: Colors.grey[50],
            ),
          ),
          
          if (_suggestions.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              constraints: const BoxConstraints(maxHeight: 150),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _suggestions.length,
                itemBuilder: (context, index) {
                  final item = _suggestions[index];
                  return ListTile(
                    title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                    subtitle: Text(item.category, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    onTap: () => _selectSuggestion(item),
                  );
                },
              ),
            ),

          const SizedBox(height: 20),

          const Text('Категория', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
          const SizedBox(height: 8),
          if (_category != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Chip(
                  label: Text(_category!, style: const TextStyle(color: Colors.white)),
                  backgroundColor: AppTheme.primaryGreen,
                  side: BorderSide.none,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _category = null;
                      _isCustomCategory = false;
                    });
                  },
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Изменить', style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            )
          else
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.grey[50],
              ),
              hint: const Text('Выберите категорию'),
              value: null,
              items: ['Овощи', 'Молочные продукты', 'Мясо и птица', 'Крупы', 'Специи'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (val) => setState(() {
                _category = val;
                _isCustomCategory = true;
              }),
            ),

          const SizedBox(height: 20),

          const Text('Количество', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _quantityController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<ProductUnit>(
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  value: _unit,
                  items: ProductUnit.values.map((u) => 
                    DropdownMenuItem(value: u, child: Text(u.localizedName))
                  ).toList(),
                  onChanged: (val) => setState(() => _unit = val!),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          const Text('Срок годности', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('+3 дня'),
                selected: _expirationDate == DateTime.now().add(const Duration(days: 3)),
                onSelected: (_) => _setExpirationOffset(3),
                backgroundColor: Colors.grey[100],
                selectedColor: AppTheme.accentOrange.withOpacity(0.2),
                labelStyle: TextStyle(
                  color: _expirationDate == DateTime.now().add(const Duration(days: 3)) ? AppTheme.accentOrange : Colors.black87,
                  fontWeight: FontWeight.bold,
                ),
              ),
              ChoiceChip(
                label: const Text('+7 дней'),
                selected: _expirationDate == DateTime.now().add(const Duration(days: 7)),
                onSelected: (_) => _setExpirationOffset(7),
                backgroundColor: Colors.grey[100],
                selectedColor: AppTheme.accentOrange.withOpacity(0.2),
                labelStyle: TextStyle(
                  color: _expirationDate == DateTime.now().add(const Duration(days: 7)) ? AppTheme.accentOrange : Colors.black87,
                  fontWeight: FontWeight.bold,
                ),
              ),
              ChoiceChip(
                label: const Text('Своя дата'),
                selected: _expirationDate != null && 
                          !_expirationDate!.isAtSameMomentAs(DateTime.now().add(const Duration(days: 3))) &&
                          !_expirationDate!.isAtSameMomentAs(DateTime.now().add(const Duration(days: 7))),
                onSelected: (_) => _pickDate(),
                backgroundColor: Colors.grey[100],
                selectedColor: AppTheme.accentOrange.withOpacity(0.2),
                labelStyle: TextStyle(
                  color: (_expirationDate != null && 
                         !_expirationDate!.isAtSameMomentAs(DateTime.now().add(const Duration(days: 3))) &&
                         !_expirationDate!.isAtSameMomentAs(DateTime.now().add(const Duration(days: 7)))) 
                      ? AppTheme.accentOrange : Colors.black87,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (_expirationDate != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'до ${_expirationDate!.day}.${_expirationDate!.month}.${_expirationDate!.year}',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),

          const SizedBox(height: 20),

          const Text('Бренд (необязательно)', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
          const SizedBox(height: 8),
          TextField(
            controller: _brandController,
            decoration: InputDecoration(
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: Colors.grey[50],
              hintText: 'Например: Мираторг',
            ),
          ),

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isValid ? _saveProduct : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentOrange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 2,
              ),
              child: const Text('Добавить в холодильник', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}