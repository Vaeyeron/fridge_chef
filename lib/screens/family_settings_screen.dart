import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/product_item.dart';

class FamilySettingsScreen extends StatefulWidget {
  const FamilySettingsScreen({super.key});

  @override
  State<FamilySettingsScreen> createState() => _FamilySettingsScreenState();
}

class _FamilySettingsScreenState extends State<FamilySettingsScreen> {
  String? _currentFamilyCode;
  String? _familyCreatedBy;
  List<FamilyMember> _familyMembers = [];
  String _joinCode = '';
  bool _isLoading = false;
  bool _showCreateOptions = false;
  bool _isCheckingFamily = true;
  bool _showMembers = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentFamily();
  }

  Future<void> _loadCurrentFamily() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _isCheckingFamily = false;
        _currentFamilyCode = null;
      });
      return;
    }
    
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
          
      final familyCode = userDoc.data()?['family_code'] as String?;
      setState(() {
        _currentFamilyCode = familyCode;
      });
      
      if (familyCode != null) {
        final familyDoc = await FirebaseFirestore.instance
            .collection('families')
            .doc(familyCode)
            .get();
            
        final membersSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .where('family_code', isEqualTo: familyCode)
            .get();
            
        final members = await Future.wait(
          membersSnapshot.docs.map((doc) async {
            final userData = doc.data() as Map<String, dynamic>;
            final email = userData['email'] as String? ?? 'Неизвестно';
            return FamilyMember(
              id: doc.id,
              email: email,
            );
          }).toList(),
        );
            
        setState(() {
          _familyCreatedBy = familyDoc.data()?['created_by'] as String?;
          _familyMembers = members;
        });
      }
    } catch (e) {
    } finally {
      setState(() {
        _isCheckingFamily = false;
      });
    }
  }

  String _generateUniqueCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = DateTime.now().microsecondsSinceEpoch;
    final code = List.generate(6, (index) {
      return chars[(random + index) % chars.length];
    }).join();
    return code;
  }

  Future<void> _createFamilyWithProducts(bool includeExisting) async {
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
      
      if (includeExisting) {
        final productsSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('products')
            .get();
            
        final batch = FirebaseFirestore.instance.batch();
        final familyProductsRef = FirebaseFirestore.instance
            .collection('families')
            .doc(familyCode)
            .collection('products');
            
        for (final doc in productsSnapshot.docs) {
          batch.set(familyProductsRef.doc(), doc.data() as Map<String, dynamic>);
        }
        
        await batch.commit();
      }
      
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
        'family_code': familyCode,
        'email': user.email,
      });
          
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Семья создана! Код: $familyCode')),
      );
      
      setState(() {
        _currentFamilyCode = familyCode;
        _familyCreatedBy = user.uid;
        _familyMembers = [
          FamilyMember(id: user.uid, email: user.email ?? 'Ваш email')
        ];
        _showCreateOptions = false;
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
          .update({
        'family_code': code,
        'email': user.email,
      });
          
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Вы присоединились к семье!')),
      );
      
      final membersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('family_code', isEqualTo: code)
          .get();
          
      final members = await Future.wait(
        membersSnapshot.docs.map((doc) async {
          final userData = doc.data() as Map<String, dynamic>;
          final email = userData['email'] as String? ?? 'Неизвестно';
          return FamilyMember(
            id: doc.id,
            email: email,
          );
        }).toList(),
      );
      
      setState(() {
        _currentFamilyCode = code;
        _familyCreatedBy = familyDoc.data()?['created_by'] as String?;
        _familyMembers = members;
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
    if (user == null || _currentFamilyCode == null) return;
    
    try {
      final membersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('family_code', isEqualTo: _currentFamilyCode)
          .get();
          
      final currentMembers = membersSnapshot.docs.map((doc) => doc.id).toList();
      final otherMembers = currentMembers.where((memberId) => memberId != user.uid).toList();
      
      if (_familyCreatedBy == user.uid && otherMembers.isNotEmpty) {
        final newCreator = otherMembers.first;
        
        await FirebaseFirestore.instance
            .collection('families')
            .doc(_currentFamilyCode!)
            .update({'created_by': newCreator});
            
        setState(() {
          _familyCreatedBy = newCreator;
        });
      }
      
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'family_code': FieldValue.delete()});
          
      if (otherMembers.isEmpty) {
        await _deleteFamilyInternal();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Вы покинули семью')),
        );
      }
      
      setState(() {
        _currentFamilyCode = null;
        _familyMembers = [];
        _showMembers = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ошибка при выходе из семьи')),
      );
    }
  }

  Future<void> _deleteFamilyInternal() async {
    if (_currentFamilyCode == null) return;
    
    try {
      final familyProductsSnapshot = await FirebaseFirestore.instance
          .collection('families')
          .doc(_currentFamilyCode!)
          .collection('products')
          .get();
          
      final batch = FirebaseFirestore.instance.batch();
      final familyProductsRef = FirebaseFirestore.instance
          .collection('families')
          .doc(_currentFamilyCode!)
          .collection('products');
          
      for (final productDoc in familyProductsSnapshot.docs) {
        batch.delete(familyProductsRef.doc(productDoc.id));
      }
      
      batch.delete(FirebaseFirestore.instance.collection('families').doc(_currentFamilyCode!));
      
      await batch.commit();
    } catch (e) {}
  }

  Future<void> _deleteFamily() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _currentFamilyCode == null) return;
    
    if (_familyCreatedBy != user.uid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Только создатель семьи может её удалить')),
      );
      return;
    }
    
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить семью?'),
        content: const Text('Вы уверены, что хотите удалить семью? Все продукты будут потеряны, и все участники будут отключены.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Удалить', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    
    if (shouldDelete != true) return;
    
    setState(() => _isLoading = true);
    
    try {
      final usersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('family_code', isEqualTo: _currentFamilyCode)
          .get();
          
      final batch = FirebaseFirestore.instance.batch();
      final usersRef = FirebaseFirestore.instance.collection('users');
      
      for (final userDoc in usersSnapshot.docs) {
        batch.update(usersRef.doc(userDoc.id), {'family_code': FieldValue.delete()});
      }
      
      final familyProductsSnapshot = await FirebaseFirestore.instance
          .collection('families')
          .doc(_currentFamilyCode!)
          .collection('products')
          .get();
          
      final familyProductsRef = FirebaseFirestore.instance
          .collection('families')
          .doc(_currentFamilyCode!)
          .collection('products');
          
      for (final productDoc in familyProductsSnapshot.docs) {
        batch.delete(familyProductsRef.doc(productDoc.id));
      }
      
      batch.delete(FirebaseFirestore.instance.collection('families').doc(_currentFamilyCode!));
      
      await batch.commit();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Семья успешно удалена')),
      );
      
      setState(() {
        _currentFamilyCode = null;
        _familyCreatedBy = null;
        _familyMembers = [];
        _showMembers = false;
        _isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ошибка при удалении семьи')),
      );
      setState(() => _isLoading = false);
    }
  }

  void _showFamilyMembers() {
    setState(() => _showMembers = true);
  }

  void _hideFamilyMembers() {
    setState(() => _showMembers = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingFamily) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Семья'),
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_showMembers) {
      return _buildFamilyMembersScreen();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Семья'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Семейный доступ',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Объедините списки продуктов со своей семьёй',
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
            const SizedBox(height: 32),
            
            if (_currentFamilyCode == null && !_showCreateOptions)
              Column(
                children: [
                  _buildModernButton(
                    'Создать семью',
                    Icons.add_circle_outline,
                    Colors.green,
                    () => setState(() => _showCreateOptions = true),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    onChanged: (value) => _joinCode = value,
                    decoration: InputDecoration(
                      labelText: 'Код семьи',
                      hintText: 'Введите код семьи',
                      prefixIcon: const Icon(Icons.qr_code_scanner),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.green.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.green.shade500, width: 2),
                      ),
                    ),
                    textCapitalization: TextCapitalization.characters,
                  ),
                  const SizedBox(height: 16),
                  _buildModernButton(
                    'Вступить в семью',
                    Icons.group_add,
                    Colors.blue,
                    _joinFamily,
                    isLoading: _isLoading,
                  ),
                ],
              )
            else if (_currentFamilyCode == null && _showCreateOptions)
              _buildCreateFamilyOptions()
            else
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.green.withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.family_restroom, color: Colors.green, size: 24),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Семья $_currentFamilyCode',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                                ),
                                if (_familyCreatedBy == FirebaseAuth.instance.currentUser?.uid)
                                  const Text(
                                    'Вы — создатель семьи',
                                    style: TextStyle(color: Colors.orange, fontSize: 14),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Все члены семьи используют один список продуктов. Изменения видны всем участникам.',
                          style: TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildModernButton(
                    'Участники (${_familyMembers.length})',
                    Icons.people,
                    Colors.green,
                    _showFamilyMembers,
                    outlined: true,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildModernButton(
                          'Покинуть семью',
                          Icons.exit_to_app,
                          Colors.red,
                          _leaveFamily,
                          outlined: true,
                        ),
                      ),
                      if (_familyCreatedBy == FirebaseAuth.instance.currentUser?.uid)
                        const SizedBox(width: 12),
                      if (_familyCreatedBy == FirebaseAuth.instance.currentUser?.uid)
                        Expanded(
                          child: _buildModernButton(
                            'Удалить семью',
                            Icons.delete,
                            Colors.red,
                            _deleteFamily,
                            outlined: true,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildModernButton(
    String text,
    IconData icon,
    Color color,
    VoidCallback onPressed, {
    bool outlined = false,
    bool isLoading = false,
  }) {
    final buttonStyle = outlined
        ? OutlinedButton.styleFrom(
            foregroundColor: color,
            side: BorderSide(color: color),
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          )
        : ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          );

    if (outlined) {
      return OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: buttonStyle,
        child: isLoading
            ? CircularProgressIndicator(color: Colors.white)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 20),
                  const SizedBox(width: 12),
                  Text(text, style: const TextStyle(fontSize: 16)),
                ],
              ),
      );
    } else {
      return ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: buttonStyle,
        child: isLoading
            ? CircularProgressIndicator(color: Colors.white)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 20),
                  const SizedBox(width: 12),
                  Text(text, style: const TextStyle(fontSize: 16)),
                ],
              ),
      );
    }
  }

  Widget _buildFamilyMembersScreen() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Участники семьи'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: _hideFamilyMembers,
        ),
      ),
      body: _familyMembers.isEmpty
          ? const Center(child: Text('Нет участников'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _familyMembers.length,
              itemBuilder: (context, index) {
                final member = _familyMembers[index];
                final isCreator = member.id == _familyCreatedBy;
                final isCurrentUser = member.id == FirebaseAuth.instance.currentUser?.uid;
                
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.green,
                      child: Icon(
                        isCreator ? Icons.star : Icons.person, // ← ИСПРАВЛЕНО
                        color: Colors.white,
                        size: isCreator ? 18 : 20,
                      ),
                    ),
                    title: Text(
                      isCurrentUser ? 'Вы' : member.email,
                      style: TextStyle(
                        fontWeight: isCreator ? FontWeight.bold : FontWeight.normal,
                        color: isCreator ? Colors.orange : null,
                        fontSize: 16,
                      ),
                    ),
                    subtitle: Text(
                      isCreator ? 'Создатель семьи' : '',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: isCurrentUser 
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : null,
                  ),
                );
              },
            ),
    );
  }

  Widget _buildCreateFamilyOptions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Выберите, что делать с вашими текущими продуктами:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const SizedBox(height: 24),
        
        _buildOptionCard(
          'Перенести мои продукты',
          'Все ваши текущие продукты будут добавлены в семейный список',
          () => _createFamilyWithProducts(true),
        ),
        
        const SizedBox(height: 12),
        
        _buildOptionCard(
          'Начать с чистого списка',
          'Семейный список будет пустым',
          () => _createFamilyWithProducts(false),
        ),
        
        const SizedBox(height: 24),
        
        TextButton.icon(
          onPressed: () => setState(() => _showCreateOptions = false),
          icon: const Icon(Icons.arrow_back, color: Colors.grey),
          label: const Text('Назад', style: TextStyle(color: Colors.grey)),
        ),
      ],
    );
  }

  Widget _buildOptionCard(String title, String subtitle, VoidCallback onTap) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Radio<bool>(
                value: true,
                groupValue: null,
                onChanged: (value) => onTap(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 14)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FamilyMember {
  final String id;
  final String email;

  FamilyMember({required this.id, required this.email});
}