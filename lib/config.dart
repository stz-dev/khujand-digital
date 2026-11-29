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
  static const showDemo = bool.fromEnvironment('SHOW_DEMO', defaultValue: true);

  /// Ключ задаётся только при локальной сборке из secrets.json.
  /// В репозитории и на публичном сайте его нет.
  static const geminiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-4-hydrogen',
  );

  /// Адрес проекта и публичный (anon) ключ Supabase.
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const cityLat = 40.2833;
  static const cityLng = 69.6222;
}
