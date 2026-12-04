import 'package:shared_preferences/shared_preferences.dart';

import 'words.dart';

enum Lang { ru, tg, en }

/// Язык интерфейса. Названия, описания и адреса мест не переводятся.
Lang appLang = Lang.ru;

const _key = 'lang';

Future<void> loadLang() async {
  final prefs = await SharedPreferences.getInstance();
  appLang = Lang.values.asNameMap()[prefs.getString(_key)] ?? Lang.ru;
}

Future<void> saveLang(Lang lang) async {
  appLang = lang;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_key, lang.name);
}

/// Перевод русской строки; незнакомая возвращается как есть.
String tr(String ru) =>
    appLang == Lang.ru ? ru : words[ru]?[appLang == Lang.tg ? 0 : 1] ?? ru;

/// Адрес для показа: переводится только пометка загрузчика «Рядом».
String localAddress(String address) {
  const near = 'Рядом: ';
  if (appLang == Lang.ru || !address.startsWith(near)) return address;
  final street = address
      .substring(near.length)
      .replaceFirst(', дом ', ', ${tr('дом')} ');
  return '${tr('Рядом')}: $street';
}

/// Строка с подстановками: свой вариант для каждого языка.
String pick(String ru, String tg, String en) => switch (appLang) {
  Lang.ru => ru,
  Lang.tg => tg,
  Lang.en => en,
};
