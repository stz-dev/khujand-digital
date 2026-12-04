/// Настройки, которые можно менять без правки экранов.
abstract final class AppConfig {
  /// Через сколько дней без подтверждения информация считается устаревшей.
  static const staleAfterDays = 90;

  /// Верхняя граница «недорого», сомони на человека.
  static const cheapUpTo = 30;

  /// Верхняя граница «средне», сомони на человека.
  static const mediumUpTo = 80;

  /// Меньше этого числа отзывов — пометка «мало оценок».
  static const fewReviewsBelow = 3;

  /// Часовой пояс Худжанда.
  static const utcOffset = Duration(hours: 5);

  static const distanceOptionsKm = [1, 3, 5];

  /// Сколько карточек показывать за один раз.
  static const pageSize = 24;

  /// Показывать вымышленные примеры вместе с настоящими местами.
  static const showDemo = bool.fromEnvironment('SHOW_DEMO');

  /// Адрес проекта и публичный (anon) ключ Supabase.
  /// Сайт проекта: на нём открываются ссылки-приглашения.
  static const siteUrl = 'https://stz-dev.github.io/khujand-digital/';

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Открытый ключ капчи Turnstile; пустой — капча выключена.
  static const turnstileSiteKey = String.fromEnvironment('TURNSTILE_SITE_KEY');

  /// Откуда приложение узнаёт о новой версии и скачивает её.
  static const latestReleaseApi =
      'https://api.github.com/repos/stz-dev/khujand-digital/releases/latest';
  static const latestReleasePage =
      'https://github.com/stz-dev/khujand-digital/releases/latest';
  static const apkUrl =
      'https://github.com/stz-dev/khujand-digital/releases/latest/download/'
      'khujand-digital.apk';

  /// Куда писать о проекте. Показываются на сайте и в приложении.
  static const contactEmail = 'khujanddigital@gmail.com';
  static const contactTelegram = 'stelzl';

  static const cityLat = 40.2833;
  static const cityLng = 69.6222;
}
