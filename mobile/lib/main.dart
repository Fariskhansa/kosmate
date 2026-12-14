import 'package:flutter/material.dart';

import 'pages/splash_page.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const KosMateApp());
}

class KosMateApp extends StatelessWidget {
  const KosMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'KosMate',
      theme: AppTheme.lightTheme,
      home: const SplashPage(),
    );
  }
}
