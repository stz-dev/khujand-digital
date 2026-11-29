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
  static const sentTitle = 'Отправлено на проверку';
  static const sentText =
      'Когда другие жители одобрят заявку, она появится у всех.';
  static const sendFailed =
      'Не получилось. Проверьте интернет и попробуйте ещё раз.';
  static const draftSaved = 'Черновик сохраняется на этом устройстве';
  static const refresh = 'Обновить';
  static const addAnother = 'Добавить ещё';
  static const serverOff = 'Сервер ещё не подключён.';
  static const events = 'Ивенты';
  static const eventsTitle = 'Ивенты Худжанда';
  static const addEvent = 'Добавить ивент';
  static const noEvents = 'Пока нет опубликованных ивентов.';
  static const newEvent = 'Новый ивент';
  static const eventPlace = 'Где проходит';
  static const pickDate = 'Выбрать дату';
  static const pickTime = 'Выбрать время';
  static const pickOnMapOptional = 'Точка на карте (по желанию)';
  static const needEventTitle = 'Напишите название (от 3 букв).';
  static const needEventTime = 'Укажите дату и время в будущем.';
  static const needEventPlace = 'Напишите, где проходит ивент.';
  static const review = 'Проверка';
  static const reviewTitle = 'На проверке';
  static const reviewRule =
      'Заявка публикуется, когда её одобрят другие жители. Свою одобрить нельзя.';
  static const nothingToReview = 'Сейчас проверять нечего.';
  static const seePoint = 'Посмотреть точку на карте';
  static const approve = 'Всё верно';
  static const reject = 'Неверно';
  static const yourItem = 'Это ваша заявка: ждём других людей';
  static const youApproved = 'Вы одобрили';
  static const youRejected = 'Вы проголосовали против';
  static const votePublished = 'Опубликовано. Спасибо!';
  static const voteRejected = 'Заявка отклонена.';
  static const voteAccepted = 'Голос принят.';
  static const ownItem = 'Свою заявку одобрить нельзя.';
  static const alreadyVoted = 'Вы уже голосовали.';
  static const voteClosed = 'Проверка этой заявки уже закончена.';
  static const tooMany = 'Слишком много заявок. Попробуйте позже.';
  static const badTime = 'Проверьте дату ивента.';
  static const notifyEvents = 'Уведомления о новых ивентах';
  static const notifyHint =
      'Пока приложение открыто — почти сразу, в фоне — примерно раз в 15 минут или реже.';
  static const notifyAndroidOnly = 'Доступно в приложении для Android.';
  static const notifyDenied =
      'Не получилось включить. Разрешите уведомления в настройках телефона.';
  static const darkTheme = 'Тёмная тема';
  static const statusPartial = 'Частично подтверждено';
  static const statusUnverified = 'Требует дополнительной проверки';
  static const illustration = 'Иллюстрация';
  static const userPhoto = 'Фото от жителя';
  static const unknown = 'Неизвестно';
  static const addressUnknown = 'Адрес неизвестен';
  static const beingChecked = 'уточняется';
  static const featured = 'Кофе, учёба и работа';
  static const edit = 'Изменить';
  static const editTitle = 'Изменить заявку';
  static const suggestEdit = 'Предложить изменение';
  static const editNote =
      'Правка появится у всех после одобрения жителями. Свои прежние голоса сбрасываются.';
  static const editEvent = 'Изменить ивент';
  static const publish = 'Опубликовать';
  static const save = 'Сохранить';
  static const eventSaved = 'Готово';
  static const eventSavedText = 'Ивент виден всем.';
  static const addPhoto = 'Добавить фото';
  static const changePhoto = 'Заменить фото';
  static const photoNote = 'Загружайте только свои снимки. Фото видно всем.';
  static const photoFailed =
      'Не получилось загрузить фото. Выберите JPG или PNG до 3 МБ.';
  static const notYours = 'Изменить может только автор с того же устройства.';
  static const kindNew = 'Новое место';
  static const kindEdit = 'Правка карточки';
  static const kindDelete = 'Удаление карточки';
  static const priceUnknownNote =
      'Цены мест пока неизвестны, поэтому условие цены не применяется.';
  static const badPhone = 'Только цифры, пробелы, скобки, + и -.';
  static const findOnMap = 'Улица, микрорайон, ориентир';
  static const locationNotFound = 'В Худжанде такое место не найдено.';
  static const geocodeFailed = 'Поиск на карте сейчас недоступен.';
  static const youAreHere = 'Вы здесь';
  static const notifyButton = 'Включить уведомления';
  static const notifyOnButton = 'Уведомления включены';
  static const notifyOff = 'Уведомления выключены.';
  static const account = 'Аккаунт';
  static const accountHint = 'Вход, регистрация и выход';
  static const signIn = 'Войти';
  static const signUp = 'Регистрация';
  static const signOut = 'Выйти';
  static const signInOrUp = 'Войти или создать аккаунт';
  static const createAccount = 'Создать аккаунт';
  static const username = 'Логин';
  static const usernameHint = 'Латинские буквы, цифры и _, от 3 до 20';
  static const password = 'Пароль';
  static const passwordHint =
      'Не меньше 8 символов. Восстановить пароль пока нельзя.';
  static const showPassword = 'Показать пароль';
  static const needPassword = 'Введите пароль.';
  static const badUsername = 'Логин: латинские буквы, цифры и _, от 3 до 20.';
  static const needLogin = 'Чтобы добавлять и голосовать, войдите в аккаунт.';
  static const badLogin = 'Неверный логин или пароль.';
  static const userExists = 'Такой логин уже занят.';
  static const weakPassword = 'Пароль не короче 8 символов.';
  static const confirmEmail =
      'Регистрация ещё не настроена: отключите Confirm email в Supabase.';
  static const slowDown = 'Слишком много попыток. Подождите немного.';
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
  static const duplicateTitle = 'Похожее место уже есть';
  static const duplicateSame = 'Это оно';
  static const duplicateOther = 'Это другое';
  static const tjNotReady =
      'Таджикский перевод ещё готовится: его должен проверить носитель языка.';
  static const language = 'Язык';
  static const addPlace = 'Добавить место';
  static const add = 'Добавить';
  static const home = 'Главная';
  static const search = 'Поиск';
  static const map = 'Карта';
  static const list = 'Список';

  static const heroTitle = 'Что ищем в Худжанде?';
  static const searchHint = 'Кафе, аптека, коворкинг…';
  static const searchLabel = 'Поиск мест';
  static const clear = 'Очистить';
  static const find = 'Найти';
  static const nearMe = 'Рядом со мной';
  static const quickQueries = [
    'Кафе',
    'Кофе',
    'Коворкинг',
    'Аптека',
    'Открыто сейчас',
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

  static String signedInAs(String name) => 'Вы вошли как $name';
  static String cluster(int n) => 'Мест рядом: $n';
  static String votes(int yes, int needed, int no) =>
      'Одобрили $yes из $needed · против: $no';
  static String found(int n) => 'Найдено: $n';
  static String km(double v) => '${v.toStringAsFixed(1)} км';
  static String upToKm(int v) => 'до $v км';
  static String stars(int n) => 'Оценка $n из 5';
}
