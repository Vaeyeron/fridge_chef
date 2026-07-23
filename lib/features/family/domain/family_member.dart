class FamilyMember {
  final String uid;
  final String email;
  final String role; // 'creator' | 'member'

  const FamilyMember({
    required this.uid,
    required this.email,
    required this.role,
  });

  factory FamilyMember.fromMap(Map<String, dynamic> map) => FamilyMember(
        uid: map['uid'] as String,
        email: map['email'] as String? ?? '',
        role: map['role'] as String? ?? 'member',
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'email': email,
        'role': role,
      };
}