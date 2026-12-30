import '../models/bill.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class BillPaymentService {
  Future<String> _token() async {
    final token = await AuthService.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Sesi login berakhir. Silakan masuk kembali.');
    }
    return token;
  }

  String _queryPath(String path, Map<String, String?> filters) {
    final values = <String, String>{
      for (final entry in filters.entries)
        if (entry.value != null && entry.value!.isNotEmpty)
          entry.key: entry.value!,
    };
    if (values.isEmpty) return path;
    return '$path?${Uri(queryParameters: values).query}';
  }

  List<Map<String, dynamic>> _list(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! List) {
      throw Exception('Format daftar dari server tidak valid.');
    }
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<List<Bill>> getBills({String? billingPeriod, String? status}) async {
    final token = await _token();
    final path = _queryPath('/bills/', {
      'billing_period': billingPeriod,
      'status': status,
    });
    final response = await ApiService.get(path, token: token);
    return _list(response).map(Bill.fromJson).toList();
  }

  Future<Bill> getBill(int id) async {
    final token = await _token();
    final response = await ApiService.get('/bills/$id', token: token);
    return Bill.fromJson(Map<String, dynamic>.from(response['data'] as Map));
  }

  Future<void> createBill(Map<String, dynamic> body) async {
    final token = await _token();
    await ApiService.post('/bills/', token: token, body: body);
  }

  Future<void> updateBill(int id, Map<String, dynamic> body) async {
    final token = await _token();
    await ApiService.put('/bills/$id', token: token, body: body);
  }

  Future<void> deleteBill(int id) async {
    final token = await _token();
    await ApiService.delete('/bills/$id', token: token);
  }

  Future<List<Payment>> getPaymentHistory({
    String? billingPeriod,
    String? verificationStatus,
  }) async {
    final token = await _token();
    final path = _queryPath('/payments/history', {
      'billing_period': billingPeriod,
      'verification_status': verificationStatus,
    });
    final response = await ApiService.get(path, token: token);
    return _list(response).map(Payment.fromJson).toList();
  }

  Future<void> confirmPayment(Map<String, dynamic> body) async {
    final token = await _token();
    await ApiService.post('/payments/confirm', token: token, body: body);
  }

  Future<void> verifyPayment(
    int paymentId, {
    required String action,
    String? rejectionReason,
  }) async {
    final token = await _token();
    final body = <String, dynamic>{'action': action};
    if (rejectionReason != null) {
      body['rejection_reason'] = rejectionReason;
    }
    await ApiService.patch(
      '/payments/$paymentId/verify',
      token: token,
      body: body,
    );
  }

  Future<List<Map<String, dynamic>>> getProperties() async {
    final token = await _token();
    return _list(await ApiService.get('/properties/', token: token));
  }

  Future<List<Map<String, dynamic>>> getRooms(int propertyId) async {
    final token = await _token();
    return _list(
      await ApiService.get('/rooms/property/$propertyId', token: token),
    );
  }

  Future<List<Map<String, dynamic>>> getTenants(int roomId) async {
    final token = await _token();
    return _list(await ApiService.get('/tenants/room/$roomId', token: token));
  }
}
