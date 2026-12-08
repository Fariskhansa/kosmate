class User {
  final int? id;
  final String name;
  final String email;
  final String? phone;
  final String passwordHash;
  final String role;

  User({
    this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.passwordHash,
    required this.role,
  });

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: int.parse(map['id'].toString()),
      name: map['name'].toString(),
      email: map['email'].toString(),
      phone: map['phone']?.toString(),
      passwordHash: map['password_hash'].toString(),
      role: map['role'].toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'password_hash': passwordHash,
      'role': role,
    };
  }
}
