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
}
