import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../l10n/lang.dart';
import '../l10n/strings.dart';
import '../theme.dart';
import 'notifications.dart';
import 'submissions.dart';

/// Настоящие push через Firebase: новые события, приглашения и напоминания.
/// Без файла android/app/google-services.json остаётся прежняя проверка
/// по расписанию (notifications.dart).
abstract final class Push {
  static bool active = false;
  static Future<bool>? _starting;
  static final _local = FlutterLocalNotificationsPlugin();
  static void Function(String event)? _open;

  static Future<bool> start([void Function(String event)? open]) {
    if (open != null) _open = open;
    return _starting ??= _start();
  }

  static Future<bool> _start() async {
    if (!EventNotifications.supported) return false;
    try {
      await Firebase.initializeApp();
    } catch (_) {
      return false; // Проект Firebase ещё не подключён.
    }
    active = true;
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
      ),
      onDidReceiveNotificationResponse: (r) => _show(r.payload),
    );
    // Канал нужен заранее: в него Android кладёт сообщения закрытому приложению.
    await _android?.createNotificationChannel(
      AndroidNotificationChannel(
        'events',
        S.events,
        importance: Importance.high,
      ),
    );
    FirebaseMessaging.onMessage.listen(_foreground);
    FirebaseMessaging.onMessageOpenedApp.listen(
      (m) => _show(m.data['event'] as String?),
    );
    final first = await FirebaseMessaging.instance.getInitialMessage();
    if (first != null) _show(first.data['event'] as String?);
    // ignore: deprecated_member_use
    FirebaseMessaging.instance.onTokenRefresh.listen((_) => register());
    await register();
    return true;
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android => _local
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  static void _show(String? event) {
    if (event != null && event.isNotEmpty) _open?.call(event);
  }

  /// Пока приложение открыто, Android сам сообщение не показывает.
  static Future<void> _foreground(RemoteMessage message) async {
    final note = message.notification;
    if (note == null) return;
    await _local.show(
      id: message.messageId.hashCode & 0x7fffffff,
      title: note.title,
      body: note.body,
      payload: message.data['event'] as String?,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'events',
          S.events,
          color: Brand.emerald,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  /// Сообщает серверу номер устройства, язык и кто вошёл.
  static Future<bool> register() async {
    if (!await start()) return false;
    try {
      // Сервер шлёт на токены устройств: прежний способ для этого надёжнее.
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return false;
      await SubmissionService.instance.saveDevice(
        token,
        appLang.name,
        await EventNotifications.isEnabled(),
      );
      return true;
    } catch (e) {
      debugPrint('push: $e');
      return false;
    }
  }

  /// Участнику события нужны напоминания: спрашиваем разрешение.
  static Future<void> remind() async {
    if (!await start()) return;
    await _android?.requestNotificationsPermission();
    await register();
  }
}
