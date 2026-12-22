import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// On-device local notifications wrapper (Android POST_NOTIFICATIONS + iOS UNUserNotificationCenter).
///
/// Remote push (FCM/APNs) requires platform Firebase/APNs credentials and is not
/// configured in this build. All methods degrade safely to no-ops on web,
/// desktop, and headless widget test bindings.
class NotificationService {
  NotificationService._();

  static const String _channelId = 'iml_ops_updates';
  static const String _channelName = 'IML Ops Updates';
  static const String _channelDescription =
      'Updates for scheduled shifts, POSM drops, collections, audits, and badge passes.';

  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<bool> initialize() async {
    if (!isSupportedPlatform) return false;
    if (_initialized) return true;

    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );

      await _plugin.initialize(initSettings);

      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.high,
        ),
      );

      _initialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestPermission() async {
    if (!isSupportedPlatform) return false;
    try {
      final ok = await initialize();
      if (!ok) return false;

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return await androidImpl?.requestNotificationsPermission() ?? false;
      }

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosImpl = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        return await iosImpl?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool?> areNotificationsEnabled() async {
    if (!isSupportedPlatform) return null;
    try {
      final ok = await initialize();
      if (!ok) return null;

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return await androidImpl?.areNotificationsEnabled();
      }

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosImpl = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final permissions = await iosImpl?.checkPermissions();
        return permissions?.isEnabled;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> show({
    required String title,
    required String body,
    int? id,
  }) async {
    if (!isSupportedPlatform) return false;
    try {
      final ok = await initialize();
      if (!ok) return false;

      final notifId = id ?? DateTime.now().millisecondsSinceEpoch.remainder(2147483647);
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );
      await _plugin.show(notifId, title, body, details);
      return true;
    } catch (_) {
      return false;
    }
  }
}
