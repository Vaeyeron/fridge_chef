import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/cooking_session.dart';
import '../../../shared/models/firestore_paths.dart';
import '../../family/presentation/providers/family_provider.dart';

final cookingSessionRepositoryProvider = Provider<CookingSessionRepository>((ref) {
  return CookingSessionRepository(ref);
});

class CookingSessionRepository {
  final Ref _ref;
  final FirebaseFirestore _firestore;

  CookingSessionRepository(this._ref) : _firestore = FirebaseFirestore.instance;

  /// Слушает активные сессии приготовления в реальном времени
  Stream<List<CookingSession>> watchActiveSessions() {
    final familyId = _ref.read(currentFamilyIdProvider);
    final path = FirestorePaths.cookingSessionsCollection(familyId: familyId);
    
    return _firestore
        .collection(path)
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => CookingSession.fromFirestore(doc)).toList());
  }

  /// Запуск сессии с РЕЗЕРВИРОВАНИЕМ продуктов через транзакцию
  Future<String> startSession(CookingSession session) async {
    final familyId = _ref.read(currentFamilyIdProvider);
    final path = FirestorePaths.cookingSessionsCollection(familyId: familyId);
    final productsPath = FirestorePaths.productsCollection(familyId: familyId);

    final sessionId = _firestore.collection(path).doc().id;

    try {
      // 1. Сначала находим кандидатов на резервирование (вне транзакции)
      final Map<String, List<DocumentSnapshot>> candidatesByIngredient = {};
      
      for (final lockedIng in session.lockedIngredients) {
        final snapshot = await _firestore
            .collection(productsPath)
            .where('normalizedName', isEqualTo: lockedIng.normalizedName)
            .orderBy('expirationDate')
            .get();
        
        candidatesByIngredient[lockedIng.normalizedName] = snapshot.docs;
      }

      // 2. Запускаем транзакцию для атомарного резервирования
      await _firestore.runTransaction((transaction) async {
        for (final lockedIng in session.lockedIngredients) {
          final candidates = candidatesByIngredient[lockedIng.normalizedName] ?? [];
          
          if (candidates.isEmpty) {
            throw Exception('Недостаточно продукта: ${lockedIng.normalizedName}');
          }

          int remainingToReserve = lockedIng.amount.toInt(); 
          
          for (final doc in candidates) {
            if (remainingToReserve <= 0) break;

            final docRef = doc.reference;
            final docSnapshot = await transaction.get(docRef);
            
            if (!docSnapshot.exists) continue;

            final data = docSnapshot.data() as Map<String, dynamic>;
            final currentQty = (data['quantityBase'] as int?) ?? 0;
            final reservedQty = (data['reservedBase'] as int?) ?? 0;
            final available = currentQty - reservedQty;

            if (available > 0) {
              final toReserve = (available < remainingToReserve) ? available : remainingToReserve;
              
              transaction.update(docRef, {
                'reservedBase': FieldValue.increment(toReserve),
              });

              remainingToReserve -= toReserve;
            }
          }

          if (remainingToReserve > 0) {
            throw Exception('Не хватает ${lockedIng.normalizedName} (нужно еще $remainingToReserve)');
          }
        }

        final sessionDocRef = _firestore.collection(path).doc(sessionId);
        transaction.set(sessionDocRef, session.toFirestore()..addAll({'id': sessionId}));
      });

      return sessionId;
    } catch (e) {
      throw Exception('Ошибка запуска готовки: $e');
    }
  }

  /// Завершение сессии: списание зарезервированного и удаление остатков
  Future<void> finishSession(String sessionId, List<Map<String, dynamic>> usedIngredients) async {
     final familyId = _ref.read(currentFamilyIdProvider);
     final sessionsPath = FirestorePaths.cookingSessionsCollection(familyId: familyId);
     final productsPath = FirestorePaths.productsCollection(familyId: familyId);

     await _firestore.runTransaction((transaction) async {
       transaction.delete(_firestore.collection(sessionsPath).doc(sessionId));

       for (final used in usedIngredients) {
         final normalizedName = used['normalizedName'];
         final amountUsed = used['amountBase'] as int;

         final snapshot = await _firestore
            .collection(productsPath)
            .where('normalizedName', isEqualTo: normalizedName)
            .orderBy('expirationDate')
            .get();
         
         int remainingToDeduct = amountUsed;

         for (final doc in snapshot.docs) {
           if (remainingToDeduct <= 0) break;
           
           final docRef = doc.reference;
           final docSnapshot = await transaction.get(docRef);
           
           if (!docSnapshot.exists) continue;

           final data = docSnapshot.data() as Map<String, dynamic>;
           final currentQty = (data['quantityBase'] as int?) ?? 0;
           final reservedQty = (data['reservedBase'] as int?) ?? 0;
           
           final toDeductFromReserved = (reservedQty < remainingToDeduct) ? reservedQty : remainingToDeduct;
           final toDeductFromTotal = remainingToDeduct;

           if (currentQty <= toDeductFromTotal) {
             transaction.delete(docRef);
           } else {
             transaction.update(docRef, {
               'quantityBase': FieldValue.increment(-toDeductFromTotal),
               'reservedBase': FieldValue.increment(-toDeductFromReserved),
             });
           }
           remainingToDeduct -= toDeductFromTotal;
         }
       }
     });
  }

  /// Отмена сессии: освобождение зарезервированных продуктов
  Future<void> cancelSession(String sessionId) async {
    final familyId = _ref.read(currentFamilyIdProvider);
    final sessionsPath = FirestorePaths.cookingSessionsCollection(familyId: familyId);
    final productsPath = FirestorePaths.productsCollection(familyId: familyId);

    final sessionDoc = await _firestore.collection(sessionsPath).doc(sessionId).get();
    if (!sessionDoc.exists) return;

    final sessionData = sessionDoc.data() as Map<String, dynamic>;
    final lockedIngredientsRaw = sessionData['lockedIngredients'] as List<dynamic>?;
    
    if (lockedIngredientsRaw == null || lockedIngredientsRaw.isEmpty) {
      await _firestore.collection(sessionsPath).doc(sessionId).delete();
      return;
    }

    final lockedIngredients = lockedIngredientsRaw.map((e) {
      final map = e as Map<String, dynamic>;
      return {
        'normalizedName': map['normalizedName'],
        'amount': map['amount'] as int,
      };
    }).toList();

    await _firestore.runTransaction((transaction) async {
      transaction.delete(_firestore.collection(sessionsPath).doc(sessionId));

      for (final lockedIng in lockedIngredients) {
        final normalizedName = lockedIng['normalizedName'] as String;
        final amountToRelease = lockedIng['amount'] as int;

        final snapshot = await _firestore
            .collection(productsPath)
            .where('normalizedName', isEqualTo: normalizedName)
            .orderBy('expirationDate')
            .get();
        
        int remainingToRelease = amountToRelease;

        for (final doc in snapshot.docs) {
          if (remainingToRelease <= 0) break;
          
          final docRef = doc.reference;
          final docSnapshot = await transaction.get(docRef);
          
          if (!docSnapshot.exists) continue;

          final data = docSnapshot.data() as Map<String, dynamic>;
          final reservedQty = (data['reservedBase'] as int?) ?? 0;
          
          if (reservedQty > 0) {
            final toRelease = (reservedQty < remainingToRelease) ? reservedQty : remainingToRelease;
            
            transaction.update(docRef, {
              'reservedBase': FieldValue.increment(-toRelease),
            });
            
            remainingToRelease -= toRelease;
          }
        }
      }
    });
  }

  /// Обновляет текущий шаг приготовления в сессии
  Future<void> updateStep(String sessionId, int newStep) async {
    final familyId = _ref.read(currentFamilyIdProvider);
    final path = FirestorePaths.cookingSessionsCollection(familyId: familyId);
    
    await _firestore.collection(path).doc(sessionId).update({
      'currentStep': newStep,
    });
  }
}