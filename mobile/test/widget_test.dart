import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/pages/home_page.dart';
import 'package:mobile/pages/login_page.dart';
import 'package:mobile/pages/register_page.dart';
import 'package:mobile/theme/app_theme.dart';

void main() {
  testWidgets('login form validates required fields', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const LoginPage()),
    );

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
  });

  testWidgets('login can open registration and select a role', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const LoginPage()),
    );

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(find.byType(RegisterPage), findsOneWidget);
    await tester.tap(find.text('Penghuni'));
    await tester.pumpAndSettle();
    expect(find.text('Buat akun KosMate'), findsOneWidget);
  });

  testWidgets('tenant dashboard links to tenant billing state', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
    final client = MockClient((request) async {
      if (request.url.path == '/api/tenants/me') {
        return http.Response(jsonEncode({'data': null}), 200);
      }
      if (request.url.path == '/api/bills/') {
        return http.Response(jsonEncode({'data': []}), 200);
      }
      if (request.url.path == '/api/payments/history') {
        return http.Response(jsonEncode({'data': []}), 200);
      }
      return http.Response('{"message":"Not found"}', 404);
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomePage(
            user: {
              'name': 'Rani',
              'email': 'rani@example.com',
              'role': 'penghuni',
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum terhubung ke kos'), findsOneWidget);
      await tester.tap(find.text('Tagihan').first);
      await tester.pumpAndSettle();

      expect(find.text('Tagihan & Pembayaran'), findsOneWidget);
      expect(find.text('Tagihan Saya'), findsOneWidget);
    }, () => client);
  });

  testWidgets('owner dashboard summarizes properties and rooms from the API', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
    final client = MockClient((request) async {
      if (request.url.path == '/api/properties/') {
        return http.Response(
          jsonEncode({
            'data': [
              {'id': 1, 'name': 'Kos Melati', 'address': 'Bandung'},
            ],
          }),
          200,
        );
      }
      if (request.url.path == '/api/rooms/property/1') {
        return http.Response(
          jsonEncode({
            'data': [
              {'room_name': 'A1', 'status': 'tersedia'},
              {'room_name': 'A2', 'status': 'terisi'},
            ],
          }),
          200,
        );
      }
      return http.Response('{"message":"Not found"}', 404);
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomePage(
            user: {
              'name': 'Budi',
              'email': 'budi@example.com',
              'role': 'pemilik',
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Kamar tersedia'), findsOneWidget);
      expect(find.text('Kamar terisi'), findsOneWidget);
      expect(find.text('Kamar di Kos Melati'), findsOneWidget);
      expect(find.text('A1'), findsOneWidget);
    }, () => client);
  });
}
