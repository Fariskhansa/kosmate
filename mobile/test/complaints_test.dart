import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/pages/complaints_page.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> complaint(int id, String title, String status) => {
  'id': '$id',
  'title': title,
  'description': 'Deskripsi $title',
  'status': status,
  'response': null,
  'created_at': '2026-12-30 09:05:00',
  'updated_at': '2026-12-30 09:05:00',
  'tenant_name': 'Rani',
  'tenant_phone': '0812',
  'room_name': 'A1',
  'property_name': 'Kos Melati',
};

void main() {
  late List<Map<String, dynamic>> complaints;
  late List<http.Request> writes;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
    complaints = [];
    writes = [];
  });

  Future<void> runPage(
    WidgetTester tester,
    Future<void> Function() body, {
    required bool isOwner,
    int statusCode = 200,
  }) {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final client = MockClient((request) async {
      if (statusCode != 200) {
        return http.Response('{"message":"Server bermasalah"}', statusCode);
      }
      if (request.method == 'GET') {
        return http.Response(jsonEncode({'data': complaints}), 200);
      }
      writes.add(request);
      return http.Response('{"message":"ok"}', 200);
    });

    return http.runWithClient(() async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: ComplaintsPage(isOwner: isOwner)),
        ),
      );
      await tester.pumpAndSettle();
      await body();
    }, () => client);
  }

  testWidgets('tenant validates and sends a complaint', (tester) async {
    await runPage(tester, isOwner: false, () async {
      expect(find.text('Belum ada keluhan'), findsOneWidget);

      await tester.tap(find.text('Buat keluhan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kirim'));
      await tester.pumpAndSettle();
      expect(find.text('Judul wajib diisi'), findsOneWidget);
      expect(writes, isEmpty);

      await tester.enterText(find.byType(TextFormField).first, 'AC rusak');
      await tester.enterText(find.byType(TextFormField).last, 'Tidak dingin');
      complaints = [complaint(1, 'AC rusak', 'menunggu')];
      await tester.tap(find.text('Kirim'));
      await tester.pumpAndSettle();

      expect(writes.single.method, 'POST');
      expect(jsonDecode(writes.single.body), {
        'title': 'AC rusak',
        'description': 'Tidak dingin',
      });
      expect(find.text('AC rusak'), findsOneWidget);
    });
  });

  testWidgets('complaints can be filtered by status', (tester) async {
    complaints = [
      complaint(1, 'AC rusak', 'menunggu'),
      complaint(2, 'Lampu mati', 'selesai'),
    ];
    await runPage(tester, isOwner: false, () async {
      await tester.tap(find.widgetWithText(ChoiceChip, 'Selesai'));
      await tester.pumpAndSettle();

      expect(find.text('AC rusak'), findsNothing);
      expect(find.text('Lampu mati'), findsOneWidget);
    });
  });

  testWidgets('tenant cannot change the complaint status', (tester) async {
    complaints = [complaint(1, 'AC rusak', 'menunggu')];
    await runPage(tester, isOwner: false, () async {
      await tester.tap(find.text('AC rusak'));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada tanggapan'), findsOneWidget);
      expect(find.text('30/12/2026 09:05'), findsNWidgets(2));
      expect(find.text('Proses keluhan'), findsNothing);
    });
  });

  testWidgets('owner must give a reason before rejecting', (tester) async {
    complaints = [complaint(1, 'AC rusak', 'menunggu')];
    await runPage(tester, isOwner: true, () async {
      await tester.tap(find.text('AC rusak'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tolak keluhan'));
      await tester.pumpAndSettle();
      expect(writes, isEmpty);

      await tester.enterText(find.byType(TextField), 'Duplikat');
      await tester.tap(find.text('Tolak keluhan'));
      await tester.pumpAndSettle();

      expect(writes.single.url.path, '/api/complaints/1/status');
      expect(jsonDecode(writes.single.body), {
        'status': 'ditolak',
        'response': 'Duplikat',
      });
      expect(find.text('Keluhan penghuni'), findsOneWidget);
    });
  });

  testWidgets('server errors offer a retry', (tester) async {
    await runPage(tester, isOwner: true, statusCode: 500, () async {
      expect(find.text('Server bermasalah'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });
  });
}
