class UserModel {
  final String uid;
  final String email;
  final String? name;
  final double? height;
  final double? weight;
  final DateTime? birthDate; // Yaş yerine doğum tarihi
  final String? gender;

  UserModel({
    required this.uid,
    required this.email,
    this.name,
    this.height,
    this.weight,
    this.birthDate,
    this.gender,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'height': height,
      'weight': weight,
      'birthDate': birthDate?.toIso8601String(), // Tarihi metne çevirip kaydediyoruz
      'gender': gender,
      'createdAt': DateTime.now().toIso8601String(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      name: map['name'],
      height: map['height']?.toDouble(),
      weight: map['weight']?.toDouble(),
      birthDate: map['birthDate'] != null ? DateTime.parse(map['birthDate']) : null,
      gender: map['gender'],
    );
  }
}