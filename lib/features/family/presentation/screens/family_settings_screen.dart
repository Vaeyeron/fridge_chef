import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/family_provider.dart';
import '../../data/family_repository.dart';
import '../../../products/data/product_repository.dart';

class FamilySettingsScreen extends ConsumerStatefulWidget {
  const FamilySettingsScreen({super.key});

  @override
  ConsumerState<FamilySettingsScreen> createState() => _FamilySettingsScreenState();
}

class _FamilySettingsScreenState extends ConsumerState<FamilySettingsScreen> {
  final _codeController = TextEditingController();
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final familyId = ref.watch(currentFamilyIdProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Семья')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Семейный доступ', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 32),
            if (familyId == null) ...[
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _createFamily,
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Создать семью'),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 20)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _codeController,
                decoration: const InputDecoration(labelText: 'Код семьи', border: OutlineInputBorder()),
                textCapitalization: TextCapitalization.characters,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _joinFamily,
                icon: const Icon(Icons.group_add),
                label: const Text('Вступить в семью'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text('Семья: $familyId', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('Все члены семьи используют один список продуктов.'),
                  ],
                ),
              ),
              const Spacer(),
              OutlinedButton(
                onPressed: _leaveFamily,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.errorRed,
                  side: const BorderSide(color: AppTheme.errorRed),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Покинуть семью'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _createFamily() async {
    setState(() => _isLoading = true);
    try {
      final code = await ref.read(familyRepositoryProvider).createFamily('user@example.com');
      await ref.read(productRepositoryProvider).migratePersonalToFamily(code);
      ref.read(currentFamilyIdProvider.notifier).setFamilyId(code);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Семья создана! Код: $code')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ошибка создания')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _joinFamily() async {
    final code = _codeController.text.trim().toUpperCase();
    if (code.isEmpty) return;
    setState(() => _isLoading = true);
    try {
      await ref.read(familyRepositoryProvider).joinFamily(code);
      ref.read(currentFamilyIdProvider.notifier).setFamilyId(code);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Вы присоединились!')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Семья не найдена')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _leaveFamily() async {
    await ref.read(familyRepositoryProvider).leaveFamily();
    ref.read(currentFamilyIdProvider.notifier).setFamilyId(null);
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }
}