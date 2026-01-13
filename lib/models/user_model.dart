class UserModel {
  final String uid;
  final String email;
  String? familyId;

  UserModel({
    required this.uid,
    required this.email,
    this.familyId,
  });

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'familyId': familyId,
      };

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: json['uid'],
      email: json['email'],
      familyId: json['familyId'],
    );
  }
}