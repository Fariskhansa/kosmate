import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/pages/tenant_bills_page.dart';
import 'package:mobile/services/notification_service.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() {
    NotificationService.debugShowOverride = null;
  });

  MockClient mockUnpaidBillClient() {
    final bill = {
      'id': '7',
      'owner_id': '1',
      'property_id': '1',
      'room_id': '1',
      'tenant_id': '1',
      'title': 'Sewa Januari',
      'billing_period': '2027-01',
      'amount': '750000.00',
      'due_date': '2027-01-10',
      'status': 'unpaid',
    };
    return MockClient((request) async {
      final data = request.url.path == '/api/bills/' ? [bill] : [];
      return http.Response(jsonEncode({'data': data}), 200);
    });
  }

  testWidgets('bill reminder button sends local notification', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});

    int? capturedId;
    String? capturedTitle;
    String? capturedBody;
    NotificationService.debugShowOverride = ({
      required id,
      required title,
      required body,
    }) async {
      capturedId = id;
      capturedTitle = title;
      capturedBody = body;
      return true;
    };

    await http.runWithClient(() async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const TenantBillsPage()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.notifications_active_outlined));
      await tester.pumpAndSettle();

      expect(capturedId, 7);
      expect(capturedTitle, 'Pengingat Tagihan KosMate');
      expect(capturedBody, contains('Sewa Januari'));
      expect(capturedBody, contains('Rp 750.000'));
      expect(capturedBody, contains('10 Jan 2027'));
      expect(find.text('Notifikasi pengingat tagihan dikirim'), findsOneWidget);
    }, mockUnpaidBillClient);
  });

  testWidgets('bill reminder shows fallback message when permission denied', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
    NotificationService.debugShowOverride = ({
      required id,
      required title,
      required body,
    }) async => false;

    await http.runWithClient(() async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const TenantBillsPage()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.notifications_active_outlined));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Izin notifikasi ditolak atau perangkat tidak mendukung notifikasi lokal.',
        ),
        findsOneWidget,
      );
    }, mockUnpaidBillClient);
  });
}
