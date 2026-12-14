import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'login_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    try {
      final token = await AuthService.getToken();
      final userData = await AuthService.getUserData();

      if (!mounted) return;

      if (token != null && token.isNotEmpty && userData != null) {
        final user = userData;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => SessionPage(
              name: user['name']?.toString() ?? 'Pengguna',
              role: user['role']?.toString() ?? '-',
            ),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const LoginPage(),
          ),
        );
      }
    } catch (e) {
      await AuthService.logout();

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginPage(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}

class SessionPage extends StatelessWidget {
  final String name;
  final String role;

  const SessionPage({
    super.key,
    required this.name,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('KosMate'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService.logout();

              if (!context.mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => const LoginPage(),
                ),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 64,
            ),
            const SizedBox(height: 16),
            const Text('Sesi Login Berhasil Dipulihkan'),
            const SizedBox(height: 12),
            Text('Nama: $name'),
            Text('Role: $role'),
          ],
        ),
      ),
    );
  }
}
