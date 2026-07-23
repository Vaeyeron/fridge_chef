import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/product.dart';
import '../../data/product_repository.dart';
import '../../../../shared/models/firestore_paths.dart'; // ✅ ИСПРАВЛЕНО
import '../../../family/presentation/providers/family_provider.dart'; // ✅ ИСПРАВЛЕНО

class EditProductScreen extends ConsumerStatefulWidget {
  final String productId;

  const EditProductScreen({super.key, required this.productId});

  @override
  ConsumerState<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends ConsumerState<EditProductScreen> {
  late TextEditingController _nameController;
  late TextEditingController _quantityController;
  late TextEditingController _brandController;
  DateTime? _expirationDate;
  ProductUnit _unit = ProductUnit.kg;
  bool _isProcessing = false;
  bool _isClosed = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _quantityController = TextEditingController();
    _brandController = TextEditingController();
  }

  @override
  void dispose() {
    _isClosed = true;
    _nameController.dispose();
    _quantityController.dispose();
    _brandController.dispose();
    super.dispose();
  }

  void _populateFields(Product product) {
    _nameController.text = product.name;
    _quantityController.text = product.displayQuantity.toString();
    _brandController.text = product.brand ?? '';
    _expirationDate = product.expirationDate;
    _unit = product.unit;
  }

  Future<void> _saveChanges(Product originalProduct) async {
    setState(() => _isProcessing = true);
    try {
      final inputQty = double.tryParse(_quantityController.text) ?? 0;
      final quantityBase = (inputQty * _unit.baseMultiplier).round();

      final updatedProduct = originalProduct.copyWith(
        name: _nameController.text.trim(),
        quantityBase: quantityBase,
        unit: _unit,
        expirationDate: _expirationDate,
        brand: _brandController.text.trim().isEmpty ? null : _brandController.text.trim(),
      );

      await ref.read(productRepositoryProvider).updateProduct(updatedProduct);

      if (mounted && !_isClosed) Navigator.pop(context);
    } catch (e) {
      if (mounted && !_isClosed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка сохранения: $e')),
        );
      }
    } finally {
      if (mounted && !_isClosed) setState(() => _isProcessing = false);
    }
  }

  Future<void> _deleteProduct(String productId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить продукт?'),
        content: const Text('Вы уверены, что хотите удалить этот продукт?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Отмена')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true), 
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRed),
            child: const Text('Удалить', style: TextStyle(color: Colors.white))
          ),
        ],
      ),
    );

    if (confirmed == true && mounted && !_isClosed) {
      try {
        await ref.read(productRepositoryProvider).deleteProduct(productId);
        if (mounted && !_isClosed) Navigator.pop(context); 
      } catch (e) {
        if (mounted && !_isClosed) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Ошибка удаления: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final familyId = ref.watch(currentFamilyIdProvider);
    final path = FirestorePaths.productsCollection(familyId: familyId);
    
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection(path).doc(widget.productId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasData && !snapshot.data!.exists) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !_isClosed) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Этот продукт уже удалён другим участником'),
                  backgroundColor: AppTheme.errorRed,
                ),
              );
            }
          });
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        if (snapshot.hasError) {
          return Scaffold(body: Center(child: Text('Ошибка: ${snapshot.error}')));
        }

        if (!snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final product = Product.fromFirestore(snapshot.data!);
        
        if (_nameController.text.isEmpty && product.name.isNotEmpty) {
          _populateFields(product);
        }

        return _buildEditorUI(product);
      },
    );
  }

  Widget _buildEditorUI(Product product) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Редактирование'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppTheme.errorRed),
            onPressed: _isProcessing ? null : () => _deleteProduct(product.id),
            tooltip: 'Удалить продукт',
          ),
        ],
      ),
      body: _isProcessing
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Название', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _quantityController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Количество', border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<ProductUnit>(
                          value: _unit,
                          items: ProductUnit.values.map((u) => DropdownMenuItem(value: u, child: Text(u.localizedName))).toList(),
                          onChanged: (val) => setState(() => _unit = val!),
                          decoration: const InputDecoration(border: OutlineInputBorder()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    title: const Text('Срок годности'),
                    subtitle: Text(_expirationDate != null ? _formatDate(_expirationDate!) : 'Не указан'),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _expirationDate ?? DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                      );
                      if (date != null) setState(() => _expirationDate = date);
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _brandController,
                    decoration: const InputDecoration(labelText: 'Бренд (необязательно)', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _saveChanges(product),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentOrange, 
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                      ),
                      child: const Text('Сохранить изменения', style: TextStyle(color: Colors.white, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'бессрочно';
    return '${date.day}.${date.month}.${date.year}';
  }
}