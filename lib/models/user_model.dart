class UserModel {
  final String uid;
  final String email;
  final String? name;
  final double? height;
  final double? weight;
  final DateTime? birthDate;
  final String? gender;

  /// Profil fotoğrafı: küçültülmüş JPEG'in base64 hali (Firestore'da saklanır).
  final String? photoBase64;

  UserModel({
    required this.uid,
    required this.email,
    this.name,
    this.height,
    this.weight,
    this.birthDate,
    this.gender,
    this.photoBase64,
  });

  /// [forCreate] true ise oluşturulma zamanı da yazılır (güncellemelerde ezilmez).
  /// Fotoğraf null ise alan hiç yazılmaz; böylece profil düzenlenirken silinmez.
  Map<String, dynamic> toMap({bool forCreate = false}) {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'height': height,
      'weight': weight,
      'birthDate': birthDate?.toIso8601String(),
      'gender': gender,
      if (forCreate) 'createdAt': DateTime.now().toIso8601String(),
      if (photoBase64 != null) 'photoBase64': photoBase64,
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
      photoBase64: map['photoBase64'],
    );
  }
}
