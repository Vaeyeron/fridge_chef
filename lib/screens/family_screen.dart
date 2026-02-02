import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FamilySettingsScreen extends StatefulWidget {
  const FamilySettingsScreen({super.key});

  @override
  State<FamilySettingsScreen> createState() => _FamilySettingsScreenState();
}

class _FamilySettingsScreenState extends State<FamilySettingsScreen> {
  String? _currentFamilyCode;
  String _joinCode = '';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentFamily();
  }

  Future<void> _loadCurrentFamily() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
        
    setState(() {
      _currentFamilyCode = userDoc.data()?['family_code'] as String?;
    });
  }

  String _generateUniqueCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = DateTime.now().microsecondsSinceEpoch;
    final code = List.generate(6, (index) {
      return chars[(random + index) % chars.length];
    }).join();
    return code;
  }

  Future<void> _createFamily() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    setState(() => _isLoading = true);
    
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
          
      if (userDoc.data()?['family_code'] != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Вы уже состоите в семье')),
        );
        setState(() => _isLoading = false);
        return;
      }
      
      String familyCode;
      QuerySnapshot existingFamily;
      
      do {
        familyCode = _generateUniqueCode();
        existingFamily = await FirebaseFirestore.instance
            .collection('families')
            .where('code', isEqualTo: familyCode)
            .get();
      } while (existingFamily.docs.isNotEmpty);
      
      await FirebaseFirestore.instance
          .collection('families')
          .doc(familyCode)
          .set({
        'code': familyCode,
        'created_by': user.uid,
        'created_at': FieldValue.serverTimestamp(),
      });
      
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'family_code': familyCode});
          
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Семья создана! Код: $familyCode')),
      );
      
      setState(() {
        _currentFamilyCode = familyCode;
        _isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ошибка при создании семьи')),
      );
      setState(() => _isLoading = false);
    }
  }

  Future<void> _joinFamily() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    final code = _joinCode.trim().toUpperCase();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите код семьи')),
      );
      return;
    }
    
    setState(() => _isLoading = true);
    
    try {
      final familyDoc = await FirebaseFirestore.instance
          .collection('families')
          .doc(code)
          .get();
          
      if (!familyDoc.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Семья с таким кодом не найдена')),
        );
        setState(() => _isLoading = false);
        return;
      }
      
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
          
      if (userDoc.data()?['family_code'] != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Вы уже состоите в семье')),
        );
        setState(() => _isLoading = false);
        return;
      }
      
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'family_code': code});
          
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Вы присоединились к семье!')),
      );
      
      setState(() {
        _currentFamilyCode = code;
        _isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ошибка при присоединении к семье')),
      );
      setState(() => _isLoading = false);
    }
  }

  Future<void> _leaveFamily() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'family_code': FieldValue.delete()});
          
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Вы покинули семью')),
      );
      
      setState(() {
        _currentFamilyCode = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ошибка при выходе из семьи')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Семья'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Семейный доступ к продуктам',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            
            if (_currentFamilyCode == null)
              Column(
                children: [
                  ElevatedButton(
                    onPressed: _isLoading ? null : _createFamily,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isLoading 
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Создать семью'),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    onChanged: (value) => _joinCode = value,
                    decoration: InputDecoration(
                      labelText: 'Код семьи',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      hintText: 'Введите код семьи',
                    ),
                    textCapitalization: TextCapitalization.characters,
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _joinFamily,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isLoading 
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Вступить в семью'),
                  ),
                ],
              )
            else
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Вы в семье:', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(_currentFamilyCode!),
                        const SizedBox(height: 8),
                        const Text(
                          'Все члены семьи используют один список продуктов. '
                          'Изменения видны всем участникам.',
                          style: TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _leaveFamily,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Покинуть семью'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}