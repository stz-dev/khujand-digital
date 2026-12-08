import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../l10n/strings.dart';
import '../theme.dart';
import 'push.dart';
import 'submissions.dart';
import '../l10n/lang.dart';

const _enabledKey = 'notify';
const _seenKey = 'notify_seen';
const _task = 'new-events';

/// Android вызывает эту функцию в фоне, даже когда приложение закрыто.
@pragma('vm:entry-point')
void backgroundDispatcher() {
  Workmanager().executeTask((_, _) async {
    try {
      await EventNotifications.check();
      return true;
    } catch (_) {
      return false;
    }
  });
}

/// Уведомления о новых событиях: приложение само спрашивает сервер.
/// Пока открыто — раз в минуту, в фоне — не чаще раза в 15 минут.
abstract final class EventNotifications {
  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
      ),
    );
    _ready = true;
  }

  static Future<bool> isEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_enabledKey) ?? false;

  /// Возвращает false, если человек не разрешил уведомления.
  static Future<bool> setEnabled(bool on) async {
    if (!supported) return false;
    final prefs = await SharedPreferences.getInstance();
    await Workmanager().initialize(backgroundDispatcher);
    if (!on) {
      await prefs.setBool(_enabledKey, false);
      await Workmanager().cancelByUniqueName(_task);
      await Push.register();
      return true;
    }
    await _init();
    final granted = await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    if (granted == false) return false;
    await prefs.setBool(_enabledKey, true);
    // С настоящими push опрашивать сервер незачем: иначе придёт дважды.
    if (await Push.register()) {
      await Workmanager().cancelByUniqueName(_task);
      return true;
    }
    await prefs.setString(_seenKey, DateTime.now().toUtc().toIso8601String());
    await Workmanager().registerPeriodicTask(
      _task,
      _task,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
    );
    return true;
  }

  static Future<void> check() async {
    // Фоновая проверка идёт отдельно и читает язык сама.
    await loadLang();
    final service = SubmissionService.instance;
    if (!supported || !service.connected || Push.active) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    if (!(prefs.getBool(_enabledKey) ?? false)) return;
    final since =
        prefs.getString(_seenKey) ?? DateTime.now().toUtc().toIso8601String();
    final events = await service.newEvents(since);
    if (events.isEmpty) return;
    await _init();
    for (final event in events) {
      await _plugin.show(
        id: event.id.hashCode & 0x7fffffff,
        title: '${S.newEvent}: ${event.title}',
        body: '${event.when}, ${event.placeName}',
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
      await prefs.setString(_seenKey, event.publishedAt!);
    }
  }
}
