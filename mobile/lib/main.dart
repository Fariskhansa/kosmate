import 'package:flutter/material.dart';

import 'pages/login_page.dart';
import 'pages/splash_page.dart';
import 'services/api_service.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await NotificationService.initialize();
  } catch (_) {
    // Abaikan bila platform belum mendukung notifikasi lokal saat startup.
  }
  runApp(const KosMateApp());
}

class KosMateApp extends StatefulWidget {
  const KosMateApp({super.key});

  @override
  State<KosMateApp> createState() => _KosMateAppState();
}

class _KosMateAppState extends State<KosMateApp> {
  bool _redirectingToLogin = false;

  @override
  void initState() {
    super.initState();
    ApiService.onUnauthorized = _handleUnauthorized;
  }

  @override
  void dispose() {
    if (ApiService.onUnauthorized == _handleUnauthorized) {
      ApiService.onUnauthorized = null;
    }
    super.dispose();
  }

  void _handleUnauthorized() {
    if (_redirectingToLogin) return;
    final navigator = appNavigatorKey.currentState;
    if (navigator == null) return;

    _redirectingToLogin = true;
    navigator
        .pushAndRemoveUntil(
          MaterialPageRoute<void>(
            builder: (_) => const LoginPage(
              message: 'Sesi login telah berakhir. Silakan masuk kembali.',
            ),
          ),
          (route) => false,
        )
        .whenComplete(() => _redirectingToLogin = false);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'KosMate',
      theme: AppTheme.lightTheme,
      home: const SplashPage(),
    );
  }
}
