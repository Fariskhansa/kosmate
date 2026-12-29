import 'api_service.dart';
import 'auth_service.dart';

class ComplaintService {
  static Future<String> _getToken() async {
    final token = await AuthService.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Sesi login berakhir. Silakan masuk kembali.');
    }

    return token;
  }

  // Mengambil riwayat pengaduan sesuai akun yang login.
  static Future<List<Map<String, dynamic>>> getComplaints() async {
    final response = await ApiService.get(
      '/complaints/',
      token: await _getToken(),
    );
    final data = response['data'];

    if (data is! List) {
      throw Exception('Format data dari server tidak valid');
    }

    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // Mengirim pengaduan baru (penghuni).
  static Future<void> createComplaint({
    required String title,
    required String description,
  }) async {
    await ApiService.post(
      '/complaints/',
      token: await _getToken(),
      body: {'title': title, 'description': description},
    );
  }

  // Memperbarui status pengaduan (pemilik).
  static Future<void> updateStatus({
    required String id,
    required String status,
    required String response,
  }) async {
    await ApiService.put(
      '/complaints/$id/status',
      token: await _getToken(),
      body: {'status': status, 'response': response},
    );
  }
}
