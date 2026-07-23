/// Перевод ошибок Firebase Auth на русский язык
class AuthErrors {
  static const Map<String, String> errorMessages = {
    'user-not-found': 'Пользователь с таким email не найден.',
    'wrong-password': 'Неверный пароль. Проверьте раскладку клавиатуры.',
    'email-already-in-use': 'Этот email уже зарегистрирован. Попробуйте войти.',
    'weak-password': 'Пароль слишком слабый. Минимум 8 символов, буквы и цифры.',
    'too-many-requests': 'Слишком много попыток. Попробуйте позже.',
    'invalid-email': 'Некорректный формат email адреса.',
    'operation-not-allowed': 'Операция запрещена. Обратитесь к поддержке.',
    'network-request-failed': 'Ошибка сети. Проверьте подключение к интернету.',
    'user-disabled': 'Аккаунт заблокирован администратором.',
    'default': 'Произошла неизвестная ошибка. Попробуйте еще раз.',
  };

  static String getMessage(String? code) {
    if (code == null) return errorMessages['default']!;
    // Удаляем префикс "auth/" если он есть
    final cleanCode = code.replaceFirst('auth/', '');
    return errorMessages[cleanCode] ?? errorMessages['default']!;
  }
}