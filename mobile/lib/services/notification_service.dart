import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const String _billChannelId = 'kosmate_bills';
  static const String _billChannelName = 'Pengingat Tagihan KosMate';
  static const String _billChannelDescription =
      'Notifikasi pengingat tagihan dan jatuh tempo kos.';

  /// Override untuk pengujian widget/unit tanpa platform channel Android.
  @visibleForTesting
  static Future<bool> Function({
    required int id,
    required String title,
    required String body,
  })? debugShowOverride;

  static Future<void> initialize() async {
    if (_initialized || kIsWeb) return;

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  static Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    try {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin == null) return true;
      final granted = await androidPlugin.requestNotificationsPermission();
      return granted ?? true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> showBillReminder({
    required int id,
    required String title,
    required String body,
  }) async {
    final override = debugShowOverride;
    if (override != null) {
      return override(id: id, title: title, body: body);
    }
    if (kIsWeb) return false;

    try {
      await initialize();
      final allowed = await requestPermission();
      if (!allowed) return false;

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _billChannelId,
          _billChannelName,
          channelDescription: _billChannelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
      );

      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
