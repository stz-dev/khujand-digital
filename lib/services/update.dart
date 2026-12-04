// Проверка обновлений приложения: последняя версия берётся из выпусков GitHub,
// минимальную разрешённую задаёт администратор (supabase/migration_8.sql).
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import 'submissions.dart';

/// Номер сборки подставляется при сборке APK; 0 — проверка выключена.
const appBuild = int.fromEnvironment('APP_BUILD');

String versionName(int build) => '1.0.$build';

class AppUpdate {
  const AppUpdate(this.latest, {this.required = false});
  final int latest;

  /// Без обновления пользоваться приложением нельзя.
  final bool required;
}

class Updates {
  Updates({this.build = appBuild, this.web = kIsWeb, http.Client? client})
    : _client = client ?? http.Client();

  static Updates instance = Updates();

  final int build;
  final bool web;
  final http.Client _client;

  /// Найденное обновление; null — установлена свежая версия.
  final found = ValueNotifier<AppUpdate?>(null);

  bool get enabled => build > 0 && !web;

  DateTime? _checkedAt;

  /// Недавно проверяли: возврат из камеры или галереи не спрашивает снова.
  /// Пока обновление обязательное, проверка идёт при каждом возврате.
  bool get recent =>
      !(found.value?.required ?? false) &&
      _checkedAt != null &&
      DateTime.now().difference(_checkedAt!) < const Duration(minutes: 30);

  static const _key = 'required_update';

  /// Обязательное обновление помнится и без интернета.
  Future<void> restore() async {
    if (!enabled) return;
    final latest = (await SharedPreferences.getInstance()).getInt(_key) ?? 0;
    if (latest > build) found.value = AppUpdate(latest, required: true);
  }

  /// Бросает исключение, если узнать последнюю версию не удалось.
  Future<AppUpdate?> check() async {
    if (!enabled) return null;
    final latest = await latestBuild();
    _checkedAt = DateTime.now();
    var minimum = 1;
    try {
      minimum = await SubmissionService.instance.minBuild();
    } catch (_) {
      // Сервер недоступен: обновление предлагается, но не навязывается.
      if (found.value?.required ?? false) return found.value;
    }
    // Требовать можно только версию, которую уже есть откуда скачать.
    final update = latest <= build
        ? null
        : AppUpdate(latest, required: build < minimum && latest >= minimum);
    final prefs = await SharedPreferences.getInstance();
    if (update?.required ?? false) {
      await prefs.setInt(_key, latest);
    } else {
      await prefs.remove(_key);
    }
    return found.value = update;
  }

  /// Номер сборки из метки последнего выпуска вида v1.0.N.
  Future<int> latestBuild() async {
    const wait = Duration(seconds: 12);
    final response = await _client
        .get(
          Uri.parse(AppConfig.latestReleaseApi),
          headers: {'Accept': 'application/vnd.github+json'},
        )
        .timeout(wait);
    if (response.statusCode == 200) {
      return _number('${(jsonDecode(response.body) as Map)['tag_name']}');
    }
    // У GitHub API лимит на один адрес, а мобильные сети делят его на многих.
    // Тогда метка берётся из адреса, на который ведёт страница выпусков.
    final request = http.Request('GET', Uri.parse(AppConfig.latestReleasePage))
      ..followRedirects = false;
    final page = await _client.send(request).timeout(wait);
    await page.stream.drain<void>().timeout(wait);
    return _number(page.headers['location']?.split('/').last ?? '');
  }

  static int _number(String tag) {
    final match = RegExp(r'^v?\d+\.\d+\.(\d+)$').firstMatch(tag);
    if (match == null) throw const BackendError('offline');
    return int.parse(match[1]!);
  }
}
