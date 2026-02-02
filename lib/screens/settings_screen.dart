import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'family_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Настройки'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // Профиль пользователя
          if (user != null)
            Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Colors.green,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                title: Text(user.email ?? 'Пользователь'),
                subtitle: const Text('Аккаунт'),
              ),
            ),

          // Семья (ОБНОВЛЁННЫЙ ЗАГОЛОВОК)
          _buildSettingsSection('Семья', [
            _buildSettingItem(
              Icons.family_restroom,
              'Семья', // ← ИЗМЕНЕНО С "Управление семьёй" НА "Семья"
              'Создать семью или присоединиться к существующей',
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FamilySettingsScreen()),
                );
              },
            ),
          ]),

          const SizedBox(height: 16),

          // Основные настройки
          _buildSettingsSection('Общие', [
            _buildSettingItem(
              Icons.notifications,
              'Уведомления',
              'Включить/выключить уведомления',
              () {},
            ),
            // УДАЛЕНА КНОПКА ЯЗЫКА
          ]),

          const SizedBox(height: 16),

          // Аккаунт
          _buildSettingsSection('Аккаунт', [
            _buildSettingItem(
              Icons.logout,
              'Выйти из аккаунта',
              'Завершить текущую сессию',
              () => _signOut(context),
            ),
          ]),

          const SizedBox(height: 32),

          // Информация о приложении
          Center(
            child: Text(
              'FridgeChef v4.10',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsSection(String title, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, bottom: 8, top: 16),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
        ),
        ...items,
      ],
    );
  }

  Widget _buildSettingItem(IconData icon, String title, String subtitle, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.green.withOpacity(0.1),
          child: Icon(icon, color: Colors.green),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}