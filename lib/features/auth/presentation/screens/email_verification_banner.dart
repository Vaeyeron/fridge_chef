import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/theme/app_theme.dart';

class EmailVerificationBanner extends ConsumerWidget {
  const EmailVerificationBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;

    // Если пользователя нет или почта подтверждена — ничего не показываем
    if (user == null || user.emailVerified) {
      return const SizedBox.shrink();
    }

    return Container(
      color: AppTheme.accentOrange.withOpacity(0.1),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppTheme.accentOrange),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Подтвердите email адрес для полного доступа.',
              style: const TextStyle(color: AppTheme.accentOrange, fontSize: 12),
            ),
          ),
          TextButton(
            onPressed: () async {
              await user.sendEmailVerification();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Письмо отправлено повторно')),
                );
              }
            },
            child: const Text('Отправить снова', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}