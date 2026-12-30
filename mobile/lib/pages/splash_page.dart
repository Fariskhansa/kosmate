import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_components.dart';
import 'home_page.dart';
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
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    Widget destination;
    try {
      final token = await AuthService.getToken();
      final user = await AuthService.getUserData();
      if (token != null &&
          token.isNotEmpty &&
          user != null &&
          const ['pemilik', 'penghuni'].contains(user['role'])) {
        if (AuthService.isTokenExpired(token)) {
          throw Exception('Sesi login berakhir');
        }
        destination = HomePage(user: user);
      } else {
        destination = const LoginPage();
      }
    } catch (error) {
      await AuthService.logout();
      destination = LoginPage(
        message:
            'Sesi sebelumnya tidak dapat dipulihkan. Silakan masuk kembali.',
      );
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandMark(size: 64),
            SizedBox(height: 24),
            SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
