import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/family_member.dart';

final familyRepositoryProvider = Provider<FamilyRepository>((ref) {
  return FamilyRepository();
});

class FamilyRepository {
  Future<String?> getCurrentFamilyId() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    return doc.data()?['familyId'] as String?;
  }

  Future<String> createFamily(String creatorEmail) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final code = _generateCode();

    final familyRef = FirebaseFirestore.instance.collection('families').doc(code);
    await familyRef.set({
      'members': [FamilyMember(uid: uid, email: creatorEmail, role: 'creator').toMap()],
      'createdAt': FieldValue.serverTimestamp(),
    });

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .update({'familyId': code});

    return code;
  }

  Future<void> joinFamily(String code) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    final email = userDoc.data()?['email'] as String? ?? '';

    await FirebaseFirestore.instance.collection('families').doc(code).update({
      'members': FieldValue.arrayUnion([
        FamilyMember(uid: uid, email: email, role: 'member').toMap()
      ])
    });

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .update({'familyId': code});
  }

  Future<void> leaveFamily() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final familyId = await getCurrentFamilyId();
    if (familyId == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .update({'familyId': FieldValue.delete()});
  }

  String _generateCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = DateTime.now().microsecondsSinceEpoch;
    return List.generate(6, (i) => chars[(random + i) % chars.length]).join();
  }
}