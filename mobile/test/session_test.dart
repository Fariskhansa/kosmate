import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/pages/home_page.dart';
import 'package:mobile/pages/login_page.dart';
import 'package:mobile/pages/splash_page.dart';
import 'package:mobile/services/auth_service.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const owner = {'name': 'Budi', 'email': 'budi@example.com', 'role': 'pemilik'};

String tokenExpiringIn(Duration duration) {
  final exp = DateTime.now().add(duration).millisecondsSinceEpoch ~/ 1000;
  final payload = base64Url.encode(utf8.encode(jsonEncode({'exp': exp})));
  return 'header.${payload.replaceAll('=', '')}.signature';
}

void main() {
  Future<void> openApp(WidgetTester tester, Widget home, String token) async {
    SharedPreferences.setMockInitialValues({
      'auth_token': token,
      'user_data': jsonEncode(owner),
    });
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: home),
    );
    await tester.pumpAndSettle();
  }

  final rejectingClient = MockClient(
    (_) async => http.Response('{"message":"Token tidak valid"}', 401),
  );

  testWidgets('expired session returns to login', (tester) async {
    await http.runWithClient(() async {
      await openApp(
        tester,
        const SplashPage(),
        tokenExpiringIn(const Duration(hours: -1)),
      );

      expect(find.byType(LoginPage), findsOneWidget);
      expect(await AuthService.getToken(), isNull);
    }, () => rejectingClient);
  });

  testWidgets('valid session opens the dashboard', (tester) async {
    await http.runWithClient(() async {
      await openApp(
        tester,
        const SplashPage(),
        tokenExpiringIn(const Duration(hours: 1)),
      );

      expect(find.byType(HomePage), findsOneWidget);
    }, () => rejectingClient);
  });

  testWidgets('owner can log out when data fails to load', (tester) async {
    await http.runWithClient(() async {
      await openApp(tester, const HomePage(user: owner), 'token');
      expect(find.text('Data belum dapat dimuat'), findsOneWidget);

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar dari akun'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
    }, () => rejectingClient);
  });
}
