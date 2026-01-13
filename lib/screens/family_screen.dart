// lib/screens/family_screen.dart
import 'package:flutter/material.dart';
import '../services/family_service.dart';
import '../services/cloud_product_service.dart';

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  final _familyNameController = TextEditingController();
  final _familyIdController = TextEditingController();

  Future<void> _createFamily() async {
    final familyId = await FamilyService.createFamily(_familyNameController.text);
    CloudProductService.setFamily(familyId);
    Navigator.pop(context);
  }

  Future<void> _joinFamily() async {
    await FamilyService.joinFamily(_familyIdController.text);
    CloudProductService.setFamily(_familyIdController.text);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Семейный доступ')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Создание семьи
            TextField(
              controller: _familyNameController,
              decoration: const InputDecoration(labelText: 'Название семьи'),
            ),
            ElevatedButton(
              onPressed: _createFamily,
              child: const Text('Создать семью'),
            ),
            const SizedBox(height: 20),
            // Присоединение к семье
            TextField(
              controller: _familyIdController,
              decoration: const InputDecoration(labelText: 'ID семьи'),
            ),
            ElevatedButton(
              onPressed: _joinFamily,
              child: const Text('Присоединиться к семье'),
            ),
          ],
        ),
      ),
    );
  }
}