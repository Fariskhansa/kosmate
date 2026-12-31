import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/pages/home_page.dart';
import 'package:mobile/pages/login_page.dart';
import 'package:mobile/pages/splash_page.dart';
import 'package:mobile/services/api_service.dart';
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
  tearDown(() {
    ApiService.onUnauthorized = null;
  });

  Future<void> openApp(WidgetTester tester, Widget home, String token) async {
    SharedPreferences.setMockInitialValues({'user_data': jsonEncode(owner)});
    FlutterSecureStorage.setMockInitialValues({'auth_token': token});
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

  test('login stores JWT in secure storage and not SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({'auth_token': 'legacy-token'});
    FlutterSecureStorage.setMockInitialValues({});
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'message': 'Login berhasil',
          'token': 'secure-jwt-token',
          'user': owner,
        }),
        200,
      ),
    );

    await http.runWithClient(() async {
      await AuthService.login(email: 'budi@example.com', password: 'secret');
    }, () => client);

    expect(await AuthService.getToken(), 'secure-jwt-token');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), isNull);
    expect(prefs.getString('user_data'), jsonEncode(owner));
  });

  test('401 response clears secure token and triggers onUnauthorized', () async {
    SharedPreferences.setMockInitialValues({'user_data': jsonEncode(owner)});
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'active-token'});
    var triggered = false;
    ApiService.onUnauthorized = () => triggered = true;

    await http.runWithClient(() async {
      await expectLater(
        ApiService.get('/properties/', token: 'active-token'),
        throwsA(isA<Exception>()),
      );
    }, () => rejectingClient);

    expect(triggered, isTrue);
    expect(await AuthService.getToken(), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('user_data'), isNull);
  });
}
