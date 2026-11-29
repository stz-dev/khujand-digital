/// Все тексты интерфейса. Для таджикского добавляется второй такой набор;
/// перевод должен проверить носитель языка.
abstract final class S {
  static const appName = 'Khujand Digital';
  static const demoBadge = 'Есть демо-примеры';
  static const demoExample = 'Демо-пример';
  static const statusOsm = 'Из OpenStreetMap, редакцией не проверено';
  static const osmCredit = '© участники OpenStreetMap';
  static const osmHours = 'По данным OpenStreetMap, не подтверждены';
  static const mapTitle = 'Худжанд на карте';
  static const openMap = 'Открыть карту';
  static const myLocation = 'Где я';
  static const zoomIn = 'Приблизить';
  static const zoomOut = 'Отдалить';
  static const showCity = 'Весь город';
  static const details = 'Подробнее';
  static const close = 'Закрыть';
  static const showMore = 'Показать ещё';
  static const locationOff =
      'Геолокация выключена. Включите её или выберите место на карте.';
  static const locationBlocked =
      'Доступ к местоположению запрещён. Разрешите его в настройках.';
  static const locationError = 'Не получилось определить, где вы.';
  static const settings = 'Настройки';
  static const aiWorking = 'Нейросеть разбирает запрос…';
  static const aiDone = 'Запрос разобран нейросетью Gemini';
  static const aiFailed = 'Нейросеть недоступна, работает обычный поиск.';
  static const aiPrivacy = 'Текст запроса отправляется в Google Gemini.';
  static const stepName = 'Название';
  static const stepPlace = 'Где находится';
  static const stepMore = 'Дополнительно';
  static const fieldName = 'Название';
  static const fieldAddress = 'Адрес и ориентир («рядом с …»)';
  static const fieldPhone = 'Телефон';
  static const fieldInstagram = 'Instagram';
  static const fieldDescription = 'Короткое описание';
  static const pickOnMap = 'Нажмите на карту, чтобы поставить точку';
  static const pointSet = 'Точка поставлена';
  static const next = 'Дальше';
  static const sendRequest = 'Отправить на проверку';
  static const needName = 'Напишите название (от 2 букв)';
  static const needCategory = 'Выберите категорию';
  static const needLocation = 'Поставьте точку или напишите адрес';
  static const draftSaved = 'Черновик сохраняется на этом устройстве';
  static const duplicateTitle = 'Похожее место уже есть';
  static const duplicateSame = 'Это оно';
  static const duplicateOther = 'Это другое';
  static const sentTitle = 'Заявка отправлена';
  static const sentText = 'Место появится на сайте после проверки.';
  static const demoSentTitle = 'Демо: заявка не отправлена';
  static const demoSentText =
      'Сервер заявок не подключён. Заявка сохранена только на этом устройстве.';
  static const sendFailed =
      'Не удалось отправить. Черновик сохранён, попробуйте ещё раз.';
  static const myRequests = 'Мои заявки';
  static const noRequests = 'Заявок пока нет.';
  static const refresh = 'Обновить статусы';
  static const addAnother = 'Добавить ещё';
  static const tjNotReady =
      'Таджикский перевод ещё готовится: его должен проверить носитель языка.';
  static const language = 'Язык';
  static const themeToggle = 'Сменить тему';
  static const addPlace = 'Добавить место';
  static const add = 'Добавить';
  static const home = 'Главная';
  static const search = 'Поиск';
  static const map = 'Карта';
  static const list = 'Список';

  static const heroTitle = 'Что ищем в Худжанде?';
  static const searchHint = 'Самса, недорогой обед…';
  static const searchLabel = 'Поиск мест';
  static const clear = 'Очистить';
  static const find = 'Найти';
  static const nearMe = 'Рядом со мной';
  static const quickQueries = [
    'Самса',
    'Недорогой обед',
    'Кофе с друзьями',
    'Красивый интерьер',
  ];

  static const wishes = 'Чего хочется?';
  static const collections = 'Подборки редакции';
  static const smallPlaces = 'Маленькие места, о которых стоит знать';
  static const smallPlacesNote =
      'Небольшие точки, которые легко пропустить в больших сервисах.';
  static const recent = 'Новое и недавно подтверждённое';
  static const showAll = 'Показать все';
  static const ctaTitle = 'Знаете место, которого здесь нет?';
  static const ctaText = 'Расскажите о нём. Мы проверим и опубликуем.';
  static const ownersTitle = 'Это ваше заведение?';
  static const ownersText = 'Подтвердите и обновляйте информацию.';
  static const ownersAction = 'Подтвердить заведение';

  static const aboutTitle = 'О проекте';
  static const aboutText =
      'Khujand Digital помогает находить места Худжанда по тому, чего вам хочется.';
  static const checkTitle = 'Как проверяется информация';
  static const checkText =
      'У каждого места указано, кто подтвердил сведения и когда. Неизвестное так и названо.';
  static const contactsTitle = 'Контакты';
  static const contactsText = 'Контакты появятся перед запуском.';

  static const soonTitle = 'Это следующий этап';
  static const soonAdd =
      'Добавление мест ещё не сделано. Сейчас это макет главной, поиска и карточки.';
  static const soonOwner = 'Подтверждение владельца ещё не сделано.';
  static const soonReport = 'Отправка сообщений об ошибках ещё не сделана.';
  static const ok = 'Понятно';

  static const results = 'Результаты';
  static const understood = 'Как понят запрос';
  static const filters = 'Фильтры';
  static const reset = 'Сбросить фильтры';
  static const apply = 'Показать';
  static const category = 'Категория';
  static const kind = 'Еда или услуга';
  static const price = 'Цена';
  static const distance = 'Расстояние';
  static const district = 'Район';
  static const features = 'Особенности';
  static const openNow = 'Открыто сейчас';
  static const openNowNote = 'Только по подтверждённым часам';
  static const smallOnly = 'Маленькие места';
  static const emptyTitle = 'Ничего не нашлось';
  static const emptyText =
      'Уберите часть фильтров или посмотрите похожие места.';
  static const similar = 'Похожие места';
  static const errorTitle = 'Не удалось загрузить места';
  static const errorText = 'Проверьте соединение и попробуйте ещё раз.';
  static const retry = 'Повторить';
  static const loading = 'Загрузка';
  static const locationDenied =
      'Не получилось определить, где вы. Выберите район.';
  static const locationOn = 'Сначала ближайшие';
  static const mapStub =
      'Макет карты: настоящая карта появится на следующем этапе.';
  static const why = 'Почему подходит';

  static const somoni = 'сомони';
  static const priceUnknown = 'Цена неизвестна';
  static const priceLow = 'Недорого';
  static const priceMedium = 'Средне';
  static const priceHigh = 'Дорого';
  static const noRatings = 'Пока нет оценок';
  static const fewRatings = 'мало оценок';

  static const statusOwner = 'Подтверждено владельцем';
  static const statusEditor = 'Проверено редакцией';
  static const statusUser = 'Добавлено пользователем, ещё не подтверждено';
  static const statusStale = 'Информация могла устареть';
  static const confirmedOn = 'Информация подтверждена';
  static const notConfirmed = 'Дата подтверждения неизвестна';

  static const back = 'Назад';
  static const daily = 'Ежедневно';
  static const pro = 'Плюс';
  static const con = 'Минус';
  static const photoStub = 'Фото появится позже';
  static const call = 'Позвонить';
  static const route = 'Маршрут';
  static const instagram = 'Instagram';
  static const share = 'Поделиться';
  static const linkCopied = 'Ссылка скопирована';
  static const linkFailed = 'Не удалось открыть ссылку';
  static const about = 'О месте';
  static const address = 'Адрес';
  static const hours = 'Часы работы';
  static const hoursUnknown = 'Часы не подтверждены';
  static const demoCoords = 'Координаты демонстрационные.';
  static const menu = 'Цены';
  static const prosCons = 'Плюсы и минусы';
  static const reviews = 'Отзывы';
  static const ownReviews = 'Отзывы на Khujand Digital';
  static const externalReviews = 'Из других источников';
  static const editorial = 'Обзор редакции';
  static const sources = 'Источники';
  static const sourceSoon = 'Ссылка на источник появится с настоящими данными';
  static const noExternal = 'Сведений из других источников нет.';
  static const example = 'Пример';
  static const leaveReview = 'Оставить отзыв';
  static const yourRating = 'Ваша оценка';
  static const yourReview = 'Ваш отзыв';
  static const send = 'Отправить';
  static const needRating = 'Поставьте оценку';
  static const needText = 'Напишите пару слов';
  static const demoNotSent = 'Демо: данные никуда не отправлены.';
  static const report = 'Сообщить об ошибке';
  static const placeNotFound = 'Такого места нет';
  static const toHome = 'На главную';

  static String reviewsCount(int n) {
    final mod10 = n % 10, mod100 = n % 100;
    if (mod10 == 1 && mod100 != 11) return '$n отзыв';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return '$n отзыва';
    }
    return '$n отзывов';
  }

  static String found(int n) => 'Найдено: $n';
  static String km(double v) => '${v.toStringAsFixed(1)} км';
  static String upToKm(int v) => 'до $v км';
  static String stars(int n) => 'Оценка $n из 5';
}
