import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/pages/edit_property_dialog.dart';
import 'package:mobile/pages/room_form_dialog.dart';
import 'package:mobile/widgets/tenant_residence_card.dart';
import 'package:mobile/theme/app_theme.dart';

void main() {
  group('Property, Room & Tenant Widget Testing', () {
    testWidgets('UI-01: Validasi form properti kosong', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Center(
              child: EditPropertyDialog(
                property: {
                  'id': '1',
                  'name': '',
                  'address': '',
                  'description': '',
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Nama properti wajib diisi'), findsOneWidget);

      expect(find.text('Alamat wajib diisi'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('UI-02: Validasi harga dan kapasitas kamar', (tester) async {
      bool submitted = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Center(
              child: RoomFormDialog(
                room: const {
                  'room_name': 'Kamar Testing',
                  'room_type': 'Standard',
                  'price': '-100000',
                  'capacity': '0',
                  'status': 'tersedia',
                },
                onSubmit: (body) async {
                  submitted = true;
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Masukkan harga yang valid'), findsOneWidget);

      expect(find.text('Kapasitas tidak valid'), findsOneWidget);

      expect(submitted, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('UI-03: Menampilkan informasi tempat tinggal', (tester) async {
      SharedPreferences.setMockInitialValues({});

      FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});

      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path.endsWith('/tenants/me'), isTrue);

        return http.Response(
          jsonEncode({
            'message': 'Informasi kos berhasil diambil',
            'data': {
              'property_name': 'Kos Alvi Residence',
              'property_address': 'Jl. Melati No. 15',
              'room_name': 'Kamar A1 Premium',
              'room_type': 'Premium',
              'price': '850000.00',
              'capacity': '1',
              'owner_name': 'Alvi',
              'owner_phone': '08000000000',
              'start_date': '2026-12-16',
              'status': 'aktif',
            },
          }),
          200,
        );
      });

      await http.runWithClient(() async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: SingleChildScrollView(child: TenantResidenceCard()),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Kos Alvi Residence'), findsOneWidget);

        expect(find.text('Kamar A1 Premium'), findsOneWidget);

        expect(find.text('Rp 850.000 / bulan'), findsOneWidget);

        expect(find.text('Alvi'), findsOneWidget);

        expect(tester.takeException(), isNull);
      }, () => client);
    });
  });
}
