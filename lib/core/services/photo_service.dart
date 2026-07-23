import 'package:firebase_storage/firebase_storage.dart';
import 'package:image/image.dart' as img; // Добавьте пакет 'image' в pubspec.yaml для сжатия
import 'package:image_picker/image_picker.dart';

class PhotoService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Загружает фото, сжимает его и возвращает URL
  Future<String?> uploadProductPhoto({
    required String familyId,
    required String productId,
    required XFile imageFile,
  }) async {
    try {
      // 1. Читаем файл
      final bytes = await imageFile.readAsBytes();
      
      // 2. Сжимаем изображение (resize до 800px, качество 80)
      final decodedImage = img.decodeImage(bytes);
      if (decodedImage == null) return null;
      
      final resizedImage = img.copyResize(decodedImage, width: 800);
      final compressedBytes = img.encodeJpg(resizedImage, quality: 80);

      // 3. Формируем путь: families/{familyId}/productPhotos/{productId}.jpg
      final fileName = '$productId.jpg';
      final ref = _storage.ref().child('families/$familyId/productPhotos/$fileName');

      // 4. Загружаем в Storage
      final uploadTask = ref.putData(compressedBytes);
      final snapshot = await uploadTask.whenComplete(() => {});
      
      // 5. Возвращаем URL
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      print('Ошибка загрузки фото: $e');
      return null;
    }
  }

  /// Удаляет фото продукта
  Future<void> deleteProductPhoto({
    required String familyId,
    required String productId,
  }) async {
    try {
      final fileName = '$productId.jpg';
      final ref = _storage.ref().child('families/$familyId/productPhotos/$fileName');
      await ref.delete();
    } catch (e) {
      // Игнорируем ошибку, если файла нет
      print('Ошибка удаления фото: $e');
    }
  }
}