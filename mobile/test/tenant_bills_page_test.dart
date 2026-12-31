import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/pages/tenant_bills_page.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('tenant sees unpaid bills with a pay button', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
    final bill = {
      'id': '1',
      'owner_id': '1',
      'property_id': '1',
      'room_id': '1',
      'tenant_id': '1',
      'title': 'Sewa Kamar',
      'billing_period': '2027-02',
      'amount': '750000.00',
      'due_date': '2027-02-10',
      'status': 'unpaid',
    };
    final client = MockClient((request) async {
      final data = request.url.path == '/api/bills/' ? [bill] : [];
      return http.Response(jsonEncode({'data': data}), 200);
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const TenantBillsPage()),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Sewa Kamar'), findsOneWidget);
      expect(find.text('Bayar'), findsOneWidget);
    }, () => client);
  });
}
