import '../database/user_repository.dart';
import 'password_service.dart';
import 'jwt_service.dart';

class AuthService {
  final UserRepository _userRepository = UserRepository();

  // REGISTER
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    String? phone,
    required String password,
    required String role,
  }) async {
    if (name.trim().isEmpty || email.trim().isEmpty || password.isEmpty) {
      throw Exception('Semua data wajib harus diisi');
    }

    if (!['pemilik', 'penghuni'].contains(role)) {
      throw Exception('Role tidak valid');
    }

    final existingUser = await _userRepository.findUserByEmail(email.trim());

    if (existingUser != null) {
      throw Exception('Email sudah terdaftar');
    }

    final passwordHash = PasswordService.hashPassword(password);

    await _userRepository.createUser(
      name: name.trim(),
      email: email.trim(),
      phone: phone,
      passwordHash: passwordHash,
      role: role,
    );

    return {
      'message': 'Registrasi berhasil',
      'email': email.trim(),
      'role': role,
    };
  }

  // LOGIN
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw Exception('Email dan password wajib diisi');
    }

    final user = await _userRepository.findUserByEmail(email.trim());

    if (user == null) {
      throw Exception('Email atau password salah');
    }

    final isPasswordValid = PasswordService.verifyPassword(
      password: password,
      passwordHash: user['password_hash'].toString(),
    );

    if (!isPasswordValid) {
      throw Exception('Email atau password salah');
    }

    final token = JwtService.generateToken(
      userId: int.parse(user['id'].toString()),
      email: user['email'].toString(),
      role: user['role'].toString(),
    );

    return {
      'message': 'Login berhasil',
      'token': token,
      'user': {
        'id': user['id'],
        'name': user['name'],
        'email': user['email'],
        'phone': user['phone'],
        'role': user['role'],
      },
    };
  }
}
