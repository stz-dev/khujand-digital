import 'lang.dart';

/// Все тексты интерфейса; переводы лежат в words.dart.
abstract final class S {
  static const appName = 'Khujand Digital';
  static String get demoBadge => tr('Есть демо-примеры');
  static String get demoExample => tr('Демо-пример');
  static String get statusOsm => tr('Из OpenStreetMap, редакцией не проверено');
  static String get osmCredit => tr('© участники OpenStreetMap');
  static String get overtureCredit =>
      tr('Телефоны и адреса части мест: Overture Maps');
  static String get osmHours => tr('По данным OpenStreetMap, не подтверждены');
  static String get mapTitle => tr('Худжанд на карте');
  static String get openMap => tr('Открыть карту');
  static String get myLocation => tr('Где я');
  static String get zoomIn => tr('Приблизить');
  static String get zoomOut => tr('Отдалить');
  static String get showCity => tr('Весь город');
  static String get details => tr('Подробнее');
  static String get close => tr('Закрыть');
  static String get sentTitle => tr('Отправлено на проверку');
  static String get sentText =>
      tr('Когда другие жители одобрят заявку, она появится у всех.');
  static String get sendFailed =>
      tr('Не получилось. Проверьте интернет и попробуйте ещё раз.');
  static String get draftSaved => tr('Черновик сохраняется на этом устройстве');
  static String get refresh => tr('Обновить');
  static String get addAnother => tr('Добавить ещё');
  static String get serverOff => tr('Сервер ещё не подключён.');
  static String get events => tr('События');
  static String get eventsTitle => tr('События Худжанда');
  static String get addEvent => tr('Добавить событие');
  static String get noEvents => tr('Пока нет опубликованных событий.');
  static String get newEvent => tr('Новое событие');
  static String get eventPlace => tr('Где проходит');
  static String get pickDate => tr('Выбрать дату');
  static String get pickTime => tr('Выбрать время');
  static String get pickOnMapOptional => tr('Точка на карте (по желанию)');
  static String get needEventTitle => tr('Напишите название (от 3 букв).');
  static String get needEventTime => tr('Укажите дату и время в будущем.');
  static String get needEventPlace => tr('Напишите, где проходит событие.');
  static String get review => tr('Проверка');
  static String get profile => tr('Профиль');
  static String get addWhat => tr('Что добавить?');
  static String get addPlaceShort => tr('Место');
  static String get addPlaceHint =>
      tr('Кафе, магазин, услуга — то, чего нет на карте');
  static String get addEventShort => tr('Событие');
  static String get addEventHint => tr('Встреча, концерт, мастер-класс');
  static String get addStoryHint =>
      tr('Историю о месте (новое меню, ремонт) добавляют на его странице.');
  static String get roundEat => tr('Поесть');
  static String get roundCoffee => tr('Кофе');
  static String get roundFriends => tr('С друзьями');
  static String get roundShops => tr('Магазины');
  static String get roundServices => tr('Услуги');
  static String get roundStudy => tr('Учёба');
  static String get roundPharmacy => tr('Аптеки');
  static String get roundAll => tr('Все');
  static String get todayTitle => tr('Сегодня в Худжанде');
  static String get quiet =>
      tr('Пока тихо. Добавьте место, фото или историю — и они появятся здесь.');
  static String get story => tr('История');
  static String get freshPhoto => tr('Новое фото');
  static String get freshPlace => tr('Новое место');
  static String get allEvents => tr('Все события');
  static String waiting(int n) => pick(
    'Ждут проверки: $n',
    'Интизори санҷиш: $n',
    'Waiting for review: $n',
  );
  static String get checkInvite => tr('Проверьте, верна ли информация');
  static String get waitingHint =>
      tr('Подтвердите новые места, фото и истории');
  static String get reviewRow => tr('Проверка заявок');
  static String get reviewRowHint =>
      tr('Новые места, фото и истории ждут ваших голосов');
  static String get settingsHint => tr('Тема, язык и приложение');
  static String get guestHint => tr(
    'Войдите, чтобы добавлять места и истории, голосовать и видеть свои заявки.',
  );
  static String get signInOrUp => tr('Войти или создать аккаунт');
  static String get myPlaces => tr('Мои места');
  static String get myEvents => tr('Мои события');
  static String get nothingYet => tr('Пока ничего нет.');
  static String get stateRejected => tr('Отклонено');
  static String get stateModerator => tr('Ждёт модератора');
  static String get statePending => tr('На проверке');
  static String get stateUnverified => tr('Не проверено');
  static String get statePublished => tr('Опубликовано');
  static String get stateDeletion => tr('Удаление карточки');
  static String get conditions => tr('Условия');
  static String get shortText => tr('Напишите хотя бы несколько слов.');
  static String get reviewTitle => tr('На проверке');
  static String get reviewRule => tr(
    'Заявка публикуется, когда её одобрят другие жители. Свою одобрить нельзя.',
  );
  static String get nothingToReview => tr('Сейчас проверять нечего.');
  static String get seePoint => tr('Посмотреть точку на карте');
  static String get approve => tr('Всё верно');
  static String get reject => tr('Неверно');
  static String get yourItem => tr('Это ваша заявка: ждём других людей');
  static String get youApproved => tr('Вы одобрили');
  static String get youRejected => tr('Вы проголосовали против');
  static String get votePublished => tr('Опубликовано. Спасибо!');
  static String get voteRejected => tr('Заявка отклонена.');
  static String get voteAccepted => tr('Голос принят.');
  static String get ownItem => tr('Свою заявку одобрить нельзя.');
  static String get alreadyVoted => tr('Вы уже голосовали.');
  static String get voteClosed => tr('Проверка этой заявки уже закончена.');
  static String get tooMany => tr('Слишком много заявок. Попробуйте позже.');
  static String get badTime => tr('Проверьте дату события.');
  static String get notifyEvents => tr('Уведомления о новых событиях');
  static String get notifyHint => tr(
    'Пока приложение открыто — почти сразу, в фоне — примерно раз в 15 минут или реже.',
  );
  static String get notifyAndroidOnly =>
      tr('Доступно в приложении для Android.');
  static String get notifyDenied => tr(
    'Не получилось включить. Разрешите уведомления в настройках телефона.',
  );
  static String get darkTheme => tr('Тёмная тема');
  static String get statusPartial => tr('Частично подтверждено');
  static String get statusUnverified => tr('Требует дополнительной проверки');
  static String get illustration => tr('Иллюстрация');
  static String get userPhoto => tr('Фото от жителя');
  static String get unknown => tr('Неизвестно');
  static String get addressUnknown => tr('Адрес неизвестен');
  static String get beingChecked => tr('уточняется');
  static String get edit => tr('Изменить');
  static String get editTitle => tr('Изменить заявку');
  static String get suggestEdit => tr('Предложить изменение');
  static String get editNote => tr(
    'Правка появится у всех после одобрения жителями. Свои прежние голоса сбрасываются.',
  );
  static String get editEvent => tr('Изменить событие');
  static String get publish => tr('Опубликовать');
  static String get save => tr('Сохранить');
  static String get eventSaved => tr('Готово');
  static String get eventSavedText => tr('Событие видно всем.');
  static String get addPhoto => tr('Добавить фото');
  static String get changePhoto => tr('Заменить фото');
  static String get photoNote =>
      tr('Загружайте только свои снимки. Фото видно всем.');
  static String get photoFailed =>
      tr('Не получилось загрузить фото. Выберите JPG или PNG до 3 МБ.');
  static String get notYours =>
      tr('Изменить может только автор с того же устройства.');
  static String get kindNew => tr('Новое место');
  static String get kindEdit => tr('Правка карточки');
  static String get kindDelete => tr('Удаление карточки');
  static String get priceUnknownNote =>
      tr('Цены мест пока неизвестны, поэтому условие цены не применяется.');
  static String get badPhone => tr('Только цифры, пробелы, скобки, + и -.');
  static String get findOnMap => tr('Улица, микрорайон, ориентир');
  static String get locationNotFound =>
      tr('В Худжанде такое место не найдено.');
  static String get geocodeFailed => tr('Поиск на карте сейчас недоступен.');
  static String get youAreHere => tr('Вы здесь');
  static String get notifyButton => tr('Включить уведомления');
  static String get notifyOnButton => tr('Уведомления включены');
  static String get notifyOff => tr('Уведомления выключены.');
  static String get account => tr('Аккаунт');
  static String get accountHint => tr('Вход, регистрация и выход');
  static String get signIn => tr('Войти');
  static String get signUp => tr('Регистрация');
  static String get signOut => tr('Выйти');
  static String get createAccount => tr('Создать аккаунт');
  static String get username => tr('Логин');
  static String get usernameHint =>
      tr('Латинские буквы, цифры и _, от 3 до 20');
  static String get password => tr('Пароль');
  static String get passwordHint =>
      tr('Не меньше 8 символов. Восстановить пароль пока нельзя.');
  static String get showPassword => tr('Показать пароль');
  static String get needPassword => tr('Введите пароль.');
  static String get badUsername =>
      tr('Логин: латинские буквы, цифры и _, от 3 до 20.');
  static String get needLogin =>
      tr('Чтобы добавлять и голосовать, войдите в аккаунт.');
  static String get badLogin => tr('Неверный логин или пароль.');
  static String get userExists => tr('Такой логин уже занят.');
  static String get weakPassword => tr('Пароль не короче 8 символов.');
  static String get confirmEmail =>
      tr('Регистрация ещё не настроена: отключите Confirm email в Supabase.');
  static String get slowDown => tr('Слишком много попыток. Подождите немного.');
  static String get showMore => tr('Показать ещё');
  static String get locationOff =>
      tr('Геолокация выключена. Включите её или выберите место на карте.');
  static String get locationBlocked =>
      tr('Доступ к местоположению запрещён. Разрешите его в настройках.');
  static String get locationError => tr('Не получилось определить, где вы.');
  static String get enableLocation => tr('Включите геолокацию');
  static String get enableLocationText =>
      tr('Тогда приложение построит маршрут от вас до этого места.');
  static String get turnOn => tr('Включить');
  static String get searchingPlace => tr('Ищем это место на карте…');
  static String get pickTarget => tr(
    'Не нашли это место на карте. Нажмите на карту там, где оно находится.',
  );
  static String get foundByAddress =>
      tr('Точка найдена по адресу и может быть неточной.');
  static String get settings => tr('Настройки');
  static String get aiWorking => tr('Нейросеть подбирает лучшее…');
  static String get aiDone => tr('Первыми показаны рекомендации ИИ');
  static String get aiFailed =>
      tr('Нейросеть недоступна, работает обычный поиск.');
  static String get aiNone =>
      tr('Нейросеть не выбрала подходящих, показан обычный поиск.');
  static String get aiPrivacy =>
      tr('Текст запроса отправляется в Google Gemini.');
  static String get stepName => tr('Название');
  static String get stepPlace => tr('Где находится');
  static String get stepMore => tr('Дополнительно');
  static String get fieldName => tr('Название');
  static String get fieldAddress => tr('Адрес и ориентир («рядом с …»)');
  static String get fieldPhone => tr('Телефон');
  static String get fieldInstagram => tr('Instagram');
  static String get fieldDescription => tr('Короткое описание');
  static String get pickOnMap =>
      tr('Найдите адрес, нажмите «Где я» (значок прицела) или на карту');
  static String get pointSet => tr('Точка поставлена');
  static String get next => tr('Дальше');
  static String get sendRequest => tr('Отправить на проверку');
  static String get needName => tr('Напишите название (от 2 букв)');
  static String get needCategory => tr('Выберите категорию');
  static String get needLocation => tr('Поставьте точку или напишите адрес');
  static String get duplicateTitle => tr('Похожее место уже есть');
  static String get duplicateSame => tr('Это оно');
  static String get duplicateOther => tr('Это другое');
  static String get tjNotReady => tr(
    'Таджикский перевод ещё готовится: его должен проверить носитель языка.',
  );
  static String get language => tr('Язык');
  static String get addPlace => tr('Добавить место');
  static String get add => tr('Добавить');
  static String get home => tr('Главная');
  static String get search => tr('Поиск');
  static String get map => tr('Карта');
  static String get list => tr('Список');

  static String get heroTitle => tr('Что ищем в Худжанде?');
  static String get searchHint => tr('Кафе, аптека, коворкинг…');
  static String get searchLabel => tr('Поиск мест');
  static String get clear => tr('Очистить');
  static String get find => tr('Найти');
  static String get nearMe => tr('Рядом со мной');
  static const quickQueries = [
    'Кафе',
    'Кофе',
    'Коворкинг',
    'Аптека',
    'Открыто сейчас',
  ];

  static String get collections => tr('Подборки редакции');
  static String get smallPlaces => tr('Маленькие места, о которых стоит знать');
  static String get smallPlacesNote =>
      tr('Небольшие точки, которые легко пропустить в больших сервисах.');
  static String get recent => tr('Новое и недавно подтверждённое');
  static String get showAll => tr('Показать все');
  static String get ctaTitle => tr('Знаете место, которого здесь нет?');
  static String get ctaText => tr(
    'Расскажите о нём. Оно появится на карте, а жители проверят сведения.',
  );
  static String get ownersTitle => tr('Это ваше заведение?');

  static String get aboutTitle => tr('О проекте');
  static String get aboutText => tr(
    'Khujand Digital помогает быстро найти нужное место и узнать, что сегодня происходит в Худжанде.',
  );
  static String get checkTitle => tr('Как проверяется информация');
  static String get checkText => tr(
    'Сведения подтверждают жители, редакция и владельцы. У каждого места видно, насколько им можно доверять.',
  );
  static String get contactsTitle => tr('Контакты');

  static String get soonTitle => tr('Это следующий этап');
  static String get soonAdd => tr(
    'Добавление мест ещё не сделано. Сейчас это макет главной, поиска и карточки.',
  );
  static String get soonOwner => tr('Подтверждение владельца ещё не сделано.');
  static String get ok => tr('Понятно');

  static String get results => tr('Результаты');
  static String get understood => tr('Как понят запрос');
  static String get statusTeam => tr('Проверено командой');
  static String get notAllowed => tr('Для этого у вашей роли нет права.');
  static String get ownRole => tr('Свою роль и свою блокировку менять нельзя.');
  static String get lastOwner =>
      tr('Это последний владелец: сначала назначьте другого.');
  static String get blockedUser =>
      tr('Человек заблокирован: сначала разблокируйте.');
  static String get isOwner => tr('Владельца заблокировать нельзя.');
  static String get ownerOnly => tr('Это право есть только у владельца.');
  static String get noPanelAccess =>
      tr('У этого аккаунта нет доступа к панели.');
  static String get allCards => tr('Все');
  static String get notCheckedByTeam => tr('Не проверены командой');
  static String get checkedByTeam => tr('Проверены командой');
  static String get checkNote => tr(
    '«Проверено» ставьте, только если сами убедились, что адрес, телефон и часы верны. Жители увидят отметку и дату.',
  );
  static String get uncheck => tr('Снять отметку');
  static String get uncheckDone => tr('Отметка снята.');
  static String get markChecked => tr('Проверено');
  static String get checkDone => tr('Отмечено как проверенное.');
  static String get staffNotes => tr('Комментарии');
  static String get fixInfo => tr('Исправить сведения');
  static String get overviewTab => tr('Обзор');
  static String get teamTab => tr('Команда');
  static String get rightsTab => tr('Права ролей');
  static String get journalTab => tr('Журнал');
  static String get statPlaces => tr('мест от жителей');
  static String get statUnverified => tr('ещё не подтверждены');
  static String get statRequests => tr('заявок ждут');
  static String get statFlagged => tr('ждут модератора');
  static String get statPhotos => tr('фото на проверке');
  static String get statReports => tr('открытых жалоб');
  static String get statEvents => tr('будущих событий');
  static String get statChecked => tr('карточек проверено командой');
  static String get statUsers => tr('пользователей');
  static String get statBlocked => tr('заблокировано');
  static String get statTeam => tr('в команде');
  static String get statAiHour => tr('запросов к ИИ за час');
  static String get statAiCached => tr('ответов ИИ в кэше');
  static String get blockedLabel => tr('Заблокирован');
  static String get thisIsYou => tr('это вы');
  static String get roleChanged => tr('Роль изменена.');
  static String get teamNote => tr(
    'У каждого сотрудника свой аккаунт. Человек сначала регистрируется, потом вы находите его по логину и выдаёте роль.',
  );
  static String get findUser => tr('Логин (от 2 букв)');
  static String get foundUsers => tr('Найденные пользователи');
  static String get nobodyFound =>
      tr('Никого не нашли. Логин должен начинаться с этих букв.');
  static String get rightsSaved => tr('Права сохранены.');
  static String get rightsNote => tr(
    'Владелец всегда имеет все права. Права с замком есть только у владельца.',
  );
  static String get journalNote => tr(
    'Журнал важных действий команды. Записи нельзя изменить или удалить из панели.',
  );
  static String get sqlEditor => tr('SQL-редактор');
  static String get deletedAccount => tr('удалённый аккаунт');
  static String get noNotes => tr('Комментариев пока нет.');
  static String get noteForTeam => tr('Заметка для команды');
  static String get trustTitle => tr('Откуда эти сведения');
  static String get originUser => tr('Добавлено жителем');
  static String get originOwner => tr('Сведения от владельца места');
  static String get originTeam => tr('Собрано командой Khujand Digital');
  static String get originDemo => tr('Демо-пример, не настоящее место');
  static String get checkAiOnly =>
      tr('Пока проверила только нейросеть: жители ещё не подтвердили');
  static String get checkPeopleNoDate => tr('Подтверждено жителями');
  static String get notCheckedTeam => tr('Командой ещё не проверено');
  static String get foundError =>
      tr('Нашли ошибку? Нажмите «Сообщить об ошибке» — модератор проверит.');

  static String checkedByTeamOn(String date) => pick(
    'Проверено командой $date',
    'Дастаи мо санҷид: $date',
    'Checked by the team on $date',
  );
  static String checkQuestion(String name) => pick(
    'Вы сами убедились, что сведения о «$name» верны?',
    'Шумо худатон боварӣ ҳосил кардед, ки маълумот дар бораи «$name» дуруст аст?',
    'Did you make sure yourself that the information about “$name” is correct?',
  );
  static String joinedOn(String date) =>
      pick('С нами с $date', 'Аз $date бо мо', 'Joined $date');
  static String lastSeenOn(String date) =>
      pick('входил $date', 'вуруд: $date', 'last seen $date');
  static String roleGivenBy(String who) =>
      pick('роль выдал $who', 'нақшро $who дод', 'role given by $who');
  static String makeOwnerQuestion(String login) => pick(
    'Сделать «$login» владельцем? У него будет полный доступ, как у вас.',
    '«$login»-ро соҳиб кунем? Ӯ мисли шумо дастрасии пурра хоҳад дошт.',
    'Make “$login” an owner? They will have full access, like you.',
  );
  static String revokeQuestion(String login) => pick(
    'Снять с «$login» роль и закрыть доступ к панели?',
    'Нақши «$login»-ро гирифта, дастрасиро ба панел пӯшем?',
    'Remove the role from “$login” and close panel access?',
  );
  static String grantQuestion(String login, String role) => pick(
    'Назначить «$login»: $role?',
    '«$login»-ро таъин кунем: $role?',
    'Assign “$login” as: $role?',
  );
  static String teamCount(int n) =>
      pick('Команда: $n', 'Даста: $n', 'Team: $n');
  static String originOsm(String? date) => date == null
      ? tr('Источник: OpenStreetMap')
      : pick(
          'Источник: OpenStreetMap, выгрузка $date',
          'Манбаъ: OpenStreetMap, боргирӣ $date',
          'Source: OpenStreetMap, export of $date',
        );
  static String addedFrom(String list) =>
      pick('Дополнено из: $list', 'Илова аз: $list', 'Added from: $list');
  static String checkTeamOn(String date) => pick(
    'Проверено командой $date',
    'Дастаи мо санҷид: $date',
    'Checked by the team on $date',
  );
  static String checkPeopleOn(String date) => pick(
    'Подтверждено голосами жителей $date',
    'Бо овоздиҳии сокинон тасдиқ шуд: $date',
    'Confirmed by residents\' votes on $date',
  );
  static String roleName(String role) => switch (role) {
    'owner' => pick('Владелец', 'Соҳиб', 'Owner'),
    'admin' => pick('Администратор', 'Маъмур', 'Administrator'),
    'moderator' => pick('Модератор', 'Модератор', 'Moderator'),
    _ => pick('Пользователь', 'Корбар', 'User'),
  };
  static String permissionName(String code) => switch (code) {
    'content.review' => pick(
      'Проверять заявки, фото, истории и карточки',
      'Санҷиши дархостҳо, аксҳо, қиссаҳо ва кортҳо',
      'Review requests, photos, stories and cards',
    ),
    'content.edit' => pick(
      'Исправлять карточки и события',
      'Ислоҳи кортҳо ва чорабиниҳо',
      'Edit cards and events',
    ),
    'content.delete' => pick(
      'Удалять карточки, события и заявки',
      'Нест кардани кортҳо, чорабиниҳо ва дархостҳо',
      'Delete cards, events and requests',
    ),
    'reports.handle' => pick(
      'Разбирать жалобы',
      'Баррасии шикоятҳо',
      'Handle reports',
    ),
    'users.block' => pick(
      'Блокировать пользователей',
      'Бастани корбарон',
      'Block users',
    ),
    'team.moderators' => pick(
      'Назначать и снимать модераторов',
      'Таъин ва озод кардани модераторҳо',
      'Assign and remove moderators',
    ),
    'stats.read' => pick('Видеть статистику', 'Дидани омор', 'View statistics'),
    'settings.app' => pick(
      'Настройки голосования и версии приложения',
      'Танзимоти овоздиҳӣ ва версияи барнома',
      'Voting and app version settings',
    ),
    'team.admins' => pick(
      'Назначать администраторов и владельцев',
      'Таъини маъмурон ва соҳибон',
      'Assign administrators and owners',
    ),
    'team.permissions' => pick(
      'Менять права ролей',
      'Иваз кардани ҳуқуқи нақшҳо',
      'Change role permissions',
    ),
    'audit.read' => pick(
      'Читать журнал действий',
      'Хондани сабти амалҳо',
      'Read the activity log',
    ),
    'settings.ai' => pick(
      'Ключ и модель нейросети',
      'Калид ва модели зеҳни сунъӣ',
      'AI key and model',
    ),
    _ => code,
  };
  static String auditAction(String action) => switch (action) {
    'place.status' => pick(
      'изменил статус места',
      'вазъи ҷойро иваз кард',
      'changed a place status',
    ),
    'place.verify' => pick(
      'подтвердил место',
      'ҷойро тасдиқ кард',
      'confirmed a place',
    ),
    'place.update' => pick(
      'исправил место',
      'ҷойро ислоҳ кард',
      'edited a place',
    ),
    'place.insert' => pick('добавил место', 'ҷой илова кард', 'added a place'),
    'place.delete' => pick(
      'удалил заявку',
      'дархостро нест кард',
      'deleted a request',
    ),
    'event.status' => pick(
      'изменил статус события',
      'вазъи чорабиниро иваз кард',
      'changed an event status',
    ),
    'event.update' => pick(
      'исправил событие',
      'чорабиниро ислоҳ кард',
      'edited an event',
    ),
    'event.insert' => pick(
      'добавил событие',
      'чорабинӣ илова кард',
      'added an event',
    ),
    'event.delete' => pick(
      'удалил событие',
      'чорабиниро нест кард',
      'deleted an event',
    ),
    'photo.update' => pick('проверил фото', 'аксро санҷид', 'reviewed a photo'),
    'photo.delete' => pick('удалил фото', 'аксро нест кард', 'deleted a photo'),
    'story.update' => pick(
      'проверил историю',
      'қиссаро санҷид',
      'reviewed a story',
    ),
    'story.delete' => pick(
      'удалил историю',
      'қиссаро нест кард',
      'deleted a story',
    ),
    'review.update' => pick(
      'скрыл или вернул отзыв',
      'фикрро пинҳон ё баргардонд',
      'hid or restored a review',
    ),
    'review.delete' => pick(
      'удалил отзыв',
      'фикрро нест кард',
      'deleted a review',
    ),
    'card.remove' => pick('убрал карточку', 'кортро гирифт', 'removed a card'),
    'card.restore' => pick(
      'вернул карточку',
      'кортро баргардонд',
      'restored a card',
    ),
    'card.check' => pick(
      'отметил карточку проверенной',
      'кортро санҷидашуда қайд кард',
      'marked a card as checked',
    ),
    'card.uncheck' => pick(
      'снял отметку проверки',
      'нишонаи санҷишро гирифт',
      'removed a check mark',
    ),
    'user.block' => pick(
      'заблокировал пользователя',
      'корбарро баст',
      'blocked a user',
    ),
    'user.unblock' => pick(
      'разблокировал пользователя',
      'корбарро кушод',
      'unblocked a user',
    ),
    'team.grant' => pick('выдал роль', 'нақш дод', 'gave a role'),
    'team.role' => pick('изменил роль', 'нақшро иваз кард', 'changed a role'),
    'team.revoke' => pick('снял роль', 'нақшро гирифт', 'removed a role'),
    'permission.grant' => pick(
      'добавил право роли',
      'ба нақш ҳуқуқ илова кард',
      'added a role permission',
    ),
    'permission.revoke' => pick(
      'убрал право роли',
      'ҳуқуқи нақшро гирифт',
      'removed a role permission',
    ),
    'settings.change' => pick(
      'изменил настройку',
      'танзимотро иваз кард',
      'changed a setting',
    ),
    'settings.ai' => pick(
      'изменил настройки нейросети',
      'танзимоти зеҳни сунъиро иваз кард',
      'changed AI settings',
    ),
    'report.dismiss' => pick(
      'закрыл жалобу',
      'шикоятро баст',
      'closed a report',
    ),
    'report.delete' => pick(
      'удалил по жалобе',
      'аз рӯи шикоят нест кард',
      'removed after a report',
    ),
    'report.block' => pick(
      'удалил по жалобе и заблокировал автора',
      'аз рӯи шикоят нест карда, муаллифро баст',
      'removed after a report and blocked the author',
    ),
    'note.add' => pick('оставил комментарий', 'шарҳ гузошт', 'left a comment'),
    _ => action,
  };

  static String ignoredWords(List<String> words) {
    final list = words.map((w) => '«$w»').join(', ');
    return pick(
      'Нет мест со словами: $list. Ищем по остальному.',
      'Ҷойҳо бо калимаҳои $list нестанд. Аз рӯи боқимонда ҷустуҷӯ мекунем.',
      'No places with the words $list. Searching by the rest.',
    );
  }

  static String get eventsHint => tr('Ищете события?');
  static String get eventsHintNote =>
      tr('Концерты, встречи и мероприятия в Худжанде — в разделе «События».');
  static String get filters => tr('Фильтры');
  static String get reset => tr('Сбросить фильтры');
  static String get apply => tr('Показать');
  static String get category => tr('Категория');
  static String get kind => tr('Еда или услуга');
  static String get price => tr('Цена');
  static String get distance => tr('Расстояние');
  static String get district => tr('Район');
  static String get features => tr('Особенности');
  static String get openNow => tr('Открыто сейчас');
  static String get openNowNote => tr('Только по подтверждённым часам');
  static String get smallOnly => tr('Маленькие места');
  static String get emptyTitle => tr('Ничего не нашлось');
  static String get emptyText =>
      tr('Уберите часть фильтров или посмотрите похожие места.');
  static String get similar => tr('Похожие места');
  static String get errorTitle => tr('Не удалось загрузить места');
  static String get errorText =>
      tr('Проверьте соединение и попробуйте ещё раз.');
  static String get retry => tr('Повторить');
  static String get loading => tr('Загрузка');
  static String get locationDenied =>
      tr('Не получилось определить, где вы. Выберите район.');
  static String get locationOn => tr('Сначала ближайшие');
  static String get mapStub =>
      tr('Макет карты: настоящая карта появится на следующем этапе.');
  static String get why => tr('Почему подходит');

  static String get somoni => tr('сомони');
  static String get priceUnknown => tr('Цена неизвестна');
  static String get priceLow => tr('Недорого');
  static String get priceMedium => tr('Средне');
  static String get priceHigh => tr('Дорого');
  static String get noRatings => tr('Пока нет оценок');
  static String get fewRatings => tr('мало оценок');

  static String get statusOwner => tr('Подтверждено владельцем');
  static String get statusEditor => tr('Проверено редакцией');
  static String get statusUser => tr('Проверено жителями');
  static String get statusStale => tr('Информация могла устареть');
  static String get confirmedOn => tr('Информация подтверждена');
  static String get notConfirmed => tr('Дата подтверждения неизвестна');

  static String get back => tr('Назад');
  static String get daily => tr('Ежедневно');
  static String get pro => tr('Плюс');
  static String get con => tr('Минус');
  static String get call => tr('Позвонить');
  static String get route => tr('Маршрут');
  static String get instagram => tr('Instagram');
  static String get share => tr('Поделиться');
  static String get linkCopied => tr('Ссылка скопирована');
  static String get linkFailed => tr('Не удалось открыть ссылку');
  static String get about => tr('О месте');
  static String get address => tr('Адрес');
  static String get hours => tr('Часы работы');
  static String get hoursUnknown => tr('Часы не подтверждены');
  static String get demoCoords => tr('Координаты демонстрационные.');
  static String get menu => tr('Цены');
  static String get prosCons => tr('Плюсы и минусы');
  static String get reviews => tr('Отзывы');
  static String get ownReviews => tr('Отзывы на Khujand Digital');
  static String get externalReviews => tr('Из других источников');
  static String get editorial => tr('Обзор редакции');
  static String get sources => tr('Источники');
  static String get sourceSoon =>
      tr('Ссылка на источник появится с настоящими данными');
  static String get noExternal => tr('Сведений из других источников нет.');
  static String get example => tr('Пример');
  static String get leaveReview => tr('Оставить отзыв');
  static String get yourRating => tr('Ваша оценка');
  static String get yourReview => tr('Ваш отзыв');
  static String get send => tr('Отправить');
  static String get needRating => tr('Поставьте оценку');
  static String get needText => tr('Напишите пару слов');
  static String get demoNotSent => tr('Демо: данные никуда не отправлены.');
  static String get report => tr('Сообщить об ошибке');
  static String get placeNotFound => tr('Такого места нет');
  static String get toHome => tr('На главную');

  static String get locating => tr('Определяем, где вы…');
  static String get pickStart => tr('Нажмите на карту, чтобы выбрать начало.');
  static String get startTooFar => tr(
    'Начало слишком далеко от Худжанда. Нажмите на карту, чтобы выбрать начало.',
  );
  static String get buildingRoute => tr('Строим маршрут…');
  static String get routeFailed => tr(
    'Не удалось построить маршрут. Проверьте интернет или выберите другую точку.',
  );
  static String get routeNoTarget => tr('Откройте место и нажмите «Маршрут».');
  static String get pointOnMap => tr('Точка на карте');
  static String get from => tr('Откуда');
  static String get notChosen => tr('Не выбрано');
  static String get yourLocation => tr('Ваше местоположение');
  static String get byFoot => tr('Пешком');
  static String get byCar => tr('На машине');
  static String get byBike => tr('На велосипеде');
  static String get fromMe => tr('От меня');
  static String get routeCredit => tr(
    'Маршрут: сервис FOSSGIS на данных © участников OpenStreetMap. Сверяйтесь с дорогой и знаками на месте.',
  );
  static String get stepArrive => tr('Вы на месте');
  static String get stepUturn => tr('Развернитесь');

  static String get pageNameOnly => tr('Имя страницы или ссылка на неё');

  static String get upcoming => tr('Ближайшие');
  static String get past => tr('Прошедшие');
  static String get noUpcoming =>
      tr('Ближайших событий пока нет. Добавьте первое.');
  static String get noPast => tr('Прошедших событий пока нет.');
  static String get today => tr('Сегодня');
  static String get tomorrow => tr('Завтра');
  static String get happeningNow => tr('Идёт сейчас');
  static String get ended => tr('Прошло');
  static String get adminPanel => tr('Админ-панель');
  static String get notAdmin => tr('У этого аккаунта нет прав администратора.');
  static String get cards => tr('Карточки');
  static String get requests => tr('Заявки');
  static String get findCard => tr('Название или адрес');
  static String get open => tr('Открыть');
  static String get delete => tr('Удалить');
  static String get restore => tr('Вернуть');
  static String get cancel => tr('Отмена');
  static String get yes => tr('Да');
  static String get decline => tr('Отклонить');
  static String get removedCards => tr('Удалённые карточки');
  static String get empty => tr('Пусто');
  static String get noRequests => tr('Заявок нет.');
  static String get cardRemoved => tr('Карточка удалена.');
  static String get cardRestored => tr('Карточка возвращена.');
  static String get deleted => tr('Удалено.');
  static String get saved => tr('Сохранено.');
  static String get voting => tr('Голосование');
  static String get approvalsNeeded => tr('Сколько одобрений нужно');
  static String get rejectionsNeeded => tr('Сколько голосов против отклоняют');
  static String get numberRange => tr('Укажите число от 1 до 50.');
  static String get geminiTitle => tr('Нейросеть Gemini');
  static String get keySet => tr('Ключ задан. Рекомендации включены.');
  static String get keyMissing => tr('Ключ не задан. Работает обычный поиск.');
  static String get newKey => tr('Новый API-ключ');
  static String get keyNote => tr(
    'Ключ уходит только на ваш сервер и обратно не показывается. Пустое поле оставляет прежний.',
  );
  static String get model => tr('Модель');
  static String get removeKey => tr('Удалить ключ');
  static String get confirmRemoveKey => tr('Удалить ключ Gemini с сервера?');
  static String get editCard => tr('Изменить карточку');
  static String get adminNote =>
      tr('Режим администратора: изменения видны всем сразу.');
  static String get removePhoto => tr('Убрать фото');

  static String get notVerified => tr('Не проверено');
  static String get onMapTitle => tr('Место уже на карте');
  static String get onMapText => tr(
    'Пока с меткой «Не проверено»: она пропадёт, когда место подтвердят жители.',
  );
  static String get moderatorTitle => tr('Отправлено модератору');
  static String get moderatorText => tr(
    'Нейросеть сомневается в заявке. Место появится, если его одобрит модератор.',
  );
  static String get voteVerified => tr('Подтверждено. Спасибо!');
  static String get voteHidden =>
      tr('Место убрано с карты и отправлено модератору.');
  static String get waitingModerator => tr('Ждёт модератора');
  static String get aiSays => tr('Нейросеть');
  static String get peopleSayWrong => tr('Жители считают, что это неверно');
  static String get confirmPlace => tr('Подтвердить');
  static String get rejectionsNote => tr(
    'Новое место уходит модератору, когда голосов против становится больше этого числа.',
  );
  static String reviewNumbers(int yes, int no) => pick(
    'Место подтверждается, когда «Всё верно» нажмут $yes человека, кроме автора. Если голосов против больше $no, место убирается с карты и уходит модератору.',
    'Ҷой пас аз тасдиқи $yes нафар (ғайр аз муаллиф) санҷида мешавад. Агар овозҳои зид аз $no зиёд бошанд, ҷой аз харита бардошта шуда, ба модератор меравад.',
    'A place is verified once $yes people other than the author confirm it. With more than $no votes against, it is removed from the map and sent to a moderator.',
  );

  static String direction(String? modifier) => switch (modifier) {
    'left' => pick('налево', 'ба чап', 'left'),
    'right' => pick('направо', 'ба рост', 'right'),
    'slight left' => pick('плавно налево', 'каме ба чап', 'slightly left'),
    'slight right' => pick('плавно направо', 'каме ба рост', 'slightly right'),
    'sharp left' => pick('резко налево', 'тез ба чап', 'sharp left'),
    'sharp right' => pick('резко направо', 'тез ба рост', 'sharp right'),
    'uturn' => pick('назад', 'ба қафо', 'back'),
    _ => pick('прямо', 'рост', 'straight'),
  };
  static String _upper(String s) => s[0].toUpperCase() + s.substring(1);
  static String stepStart(String road) => road.isEmpty
      ? pick('Начните движение', 'Ҳаракатро оғоз кунед', 'Start moving')
      : pick(
          'Начните движение по $road',
          'Ҳаракатро аз $road оғоз кунед',
          'Head out on $road',
        );
  static String stepTurn(String dir, String road) => road.isEmpty
      ? pick('Поверните $dir', '${_upper(dir)} гардед', 'Turn $dir')
      : pick(
          'Поверните $dir на $road',
          '${_upper(dir)} гардед ба $road',
          'Turn $dir onto $road',
        );
  static String stepKeep(String dir, String road) =>
      pick('Держитесь $dir', '${_upper(dir)} равед', 'Keep $dir') +
      (road.isEmpty ? '' : ', $road');
  static String stepStraight(String road) => road.isEmpty
      ? pick('Продолжайте прямо', 'Рост равед', 'Continue straight')
      : pick(
          'Продолжайте прямо по $road',
          'Рост равед аз $road',
          'Continue straight on $road',
        );
  static String stepRoundabout(int? exit, String road) {
    final out = exit == null
        ? pick('сверните', 'гардед', 'take the exit')
        : pick('$exit-й съезд', 'баромади $exit-ум', 'take exit $exit');
    final base = pick(
      'На кольце $out',
      'Дар ҳалқа $out',
      'At the roundabout $out',
    );
    return road.isEmpty ? base : '$base ${pick('на', 'ба', 'onto')} $road';
  }

  static String meters(double m) => m >= 1000
      ? km(m / 1000)
      : '${(m / 10).round().clamp(1, 100) * 10} ${pick('м', 'м', 'm')}';
  static String duration(double seconds) {
    final minutes = (seconds / 60).round().clamp(1, 100000);
    final min = pick('мин', 'дақ', 'min');
    return minutes < 60
        ? '$minutes $min'
        : '${minutes ~/ 60} ${pick('ч', 'соат', 'h')} ${minutes % 60} $min';
  }

  static String reviewsCount(int n) {
    if (appLang == Lang.tg) return '$n тақриз';
    if (appLang == Lang.en) return n == 1 ? '1 review' : '$n reviews';
    final mod10 = n % 10, mod100 = n % 100;
    if (mod10 == 1 && mod100 != 11) return '$n отзыв';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return '$n отзыва';
    }
    return '$n отзывов';
  }

  static String signedInAs(String name) => pick(
    'Вы вошли как $name',
    'Шумо ҳамчун $name даромадед',
    'Signed in as $name',
  );
  static String cluster(int n) =>
      pick('Мест рядом: $n', 'Ҷойҳои наздик: $n', 'Places nearby: $n');
  static String votes(int yes, int needed, int no) => pick(
    'Одобрили $yes из $needed · против: $no',
    'Тасдиқ карданд: $yes аз $needed · зид: $no',
    'Approved: $yes of $needed · against: $no',
  );
  static String found(int n) => pick('Найдено: $n', 'Ёфт шуд: $n', 'Found: $n');
  static String km(double v) =>
      '${v.toStringAsFixed(1)} ${pick('км', 'км', 'km')}';
  static String upToKm(int v) => pick('до $v км', 'то $v км', 'up to $v km');
  static String stars(int n) =>
      pick('Оценка $n из 5', 'Баҳо $n аз 5', 'Rating $n of 5');
  static String step(int n, String title) => pick(
    'Шаг $n из 3: $title',
    'Қадами $n аз 3: $title',
    'Step $n of 3: $title',
  );
  static String inDays(int n) =>
      pick('Через $n дн.', 'Пас аз $n рӯз', 'In $n days');
  static String confirmRemove(String name) => pick(
    'Удалить «$name»? Вернуть можно ниже.',
    '«$name» нест карда шавад? Дар поён барқарор кардан мумкин.',
    'Delete “$name”? You can restore it below.',
  );
  static String confirmForever(String name) => pick(
    'Удалить «$name» навсегда?',
    '«$name» тамоман нест шавад?',
    'Delete “$name” permanently?',
  );
  static String requestStatus(String status) => switch (status) {
    'published' => pick('Опубликовано', 'Нашр шуд', 'Published'),
    'rejected' => pick('Отклонено', 'Рад шуд', 'Rejected'),
    _ => pick('На проверке', 'Дар санҷиш', 'Under review'),
  };
  static String get website => tr('Сайт');
  static String get contacts => tr('Контакты');
  static String get phoneUnknown => tr('Телефон неизвестен');
  static String get exampleReviews => tr('Отзывы (демо-пример)');
  static String get hideFilters => tr('Скрыть фильтры');
  static String get moreFilters => tr('Все фильтры');
  static String get mapMarkers => tr('Метки на карте');
  static String get placesLayer => tr('Места');
  static String get verifiedOnly => tr('Только проверенные');
  static String get friendsOnly => tr('Для друзей');
  static String get joinEvent => tr('Участвовать');
  static String get youGoing => tr('Вы участвуете');
  static String get editInvite => tr('Изменить и пригласить');
  static String get whoSees => tr('Кто увидит событие');
  static String get publicEvent => tr('Открытое: видят все');
  static String get privateEvent => tr('Закрытое: только для друзей');
  static String get friendLogins => tr('Логины друзей через запятую');
  static String get loginsNote => tr(
    'После сохранения появится ссылка-приглашение. Если убрать человека из списка, старая ссылка перестанет работать.',
  );
  static String get organizerContact => tr('Контакт организатора (по желанию)');
  static String get copyLink => tr('Скопировать ссылку');
  static String get privateSaved =>
      tr('Событие видят только вы и приглашённые.');
  static String get enterInvite => tr('Ввести приглашение');
  static String get inviteHint => tr('Ссылка или код приглашения');
  static String get joinInvite => tr('Присоединиться');
  static String get inviteAccepted =>
      tr('Приглашение принято: событие появилось в списке.');
  static String get inviteLogin =>
      tr('Чтобы принять приглашение, войдите в аккаунт.');
  static String get badInvite =>
      tr('Ссылка-приглашение больше не действует. Попросите у автора новую.');
  static String get eventOver => tr('Это событие уже прошло.');
  static String get noAccess => tr('Не найдено или у вас нет доступа.');
  static String get notReady =>
      tr('База данных ещё не обновлена: выполните supabase/migration_6.sql.');
  static String get socials => tr('Социальные сети');
  static String get telegramField =>
      tr('Telegram (по желанию, имя или ссылка)');
  static String get tiktokField => tr('TikTok (по желанию, имя или ссылка)');
  static String get badTiktok => tr('В TikTok укажите имя или ссылку.');
  static String get whatsappField => tr('WhatsApp (по желанию, номер)');
  static String get websiteField => tr('Сайт (по желанию)');
  static String get badTelegram => tr('В Telegram укажите только имя.');
  static String get badWhatsapp => tr('В WhatsApp укажите номер телефона.');
  static String get badWebsite =>
      tr('Адрес сайта должен начинаться с https://');
  static String get communityOff => tr('Отзывы и фото пока недоступны.');
  static String get residentPhotos => tr('Фото жителей');
  static String get noPhotos => tr('Пока нет фото.');
  static String get placePhoto => tr('Фото места');
  static String get waitingReview => tr('Ждёт проверки');
  static String get deletePhoto => tr('Удалить фото');
  static String get deletePhotoQuestion => tr('Удалить это фото?');
  static String get photoDeleted => tr('Фото удалено.');
  static String get addPhotos => tr('Добавить фото');
  static String get uploading => tr('Загружаем…');
  static String get photoAdded => tr('Фото добавлено.');
  static String get photoSent => tr('Фото отправлено на проверку жителям.');
  static String get photosNote =>
      tr('До 4 за раз. Только свои снимки: их проверят жители.');
  static String get userReviews => tr('Отзывы');
  static String get reviewOptional =>
      tr('Что понравилось, а что нет (по желанию)');
  static String get updateReview => tr('Обновить отзыв');
  static String get thanksReview => tr('Спасибо за отзыв!');
  static String get noReviewsFirst => tr('Пока нет отзывов. Будьте первым.');
  static String get deleteReviewQuestion => tr('Удалить этот отзыв?');
  static String get reviewDeleted => tr('Отзыв удалён.');
  static String get newPhotos => tr('Новые фото');
  static String get noNewPhotos => tr('Новых фото нет.');
  static String get photoQuestion => tr('На снимке действительно это место?');
  static String get yourPhoto => tr('Это ваше фото: ждём других людей');
  static String get photoToModerator => tr('Фото отправлено модератору.');
  static String get photosTab => tr('Фото');
  static String going(int n) =>
      pick('Участвуют: $n', 'Иштирок мекунанд: $n', 'Going: $n');
  static String attended(int n) =>
      pick('Участвовало: $n', 'Иштирок карданд: $n', 'Attended: $n');
  static String contactIs(String c) =>
      pick('Контакт: $c', 'Тамос: $c', 'Contact: $c');
  static String unknownLogins(String l) => pick(
    'Таких логинов нет: $l',
    'Чунин логинҳо нестанд: $l',
    'No such logins: $l',
  );
  static String get email => tr('Почта');
  static String get emailOrLogin => tr('Почта или старый логин');
  static String get forgotPassword => tr('Забыли пароль?');
  static String get emailCode => tr('Код из письма');
  static String get resendCode => tr('Отправить код ещё раз');
  static String get getCode => tr('Получить код');
  static String get confirmCode => tr('Подтвердить');
  static String get changePassword => tr('Сменить пароль');
  static String get codeIntro =>
      tr('Мы отправили код на вашу почту. Проверьте и папку «Спам».');
  static String get forgotIntro =>
      tr('Укажите почту аккаунта: пришлём код для нового пароля.');
  static String get resetIntro => tr(
    'Если аккаунт с этой почтой есть, код уже отправлен. Введите его и новый пароль.',
  );
  static String get badEmail => tr('Проверьте адрес почты.');
  static String get needLoginOrEmail => tr('Введите почту или логин.');
  static String get needCode => tr('Введите код из письма.');
  static String get needAgree =>
      tr('Нужно принять правила и политику конфиденциальности.');
  static String get agree =>
      tr('Принимаю правила и политику конфиденциальности');
  static String get rules => tr('Правила');
  static String get privacyPolicy => tr('Политика конфиденциальности');
  static String get codeSent => tr('Код отправлен на почту.');
  static String get emailLinked => tr('Почта привязана.');
  static String get newEmail => tr('Новый адрес');
  static String get noEmailLinked => tr(
    'Почта не привязана: если забудете пароль, восстановить его будет нельзя.',
  );
  static String get newPasswordTitle => tr('Новый пароль');
  static String get passwordChanged => tr('Пароль изменён.');
  static String get accountDeletion => tr('Удаление аккаунта');
  static String get deleteAccountNote => tr(
    'Удалятся ваш аккаунт, отзывы, фото, события и голоса. Уже опубликованные места останутся в каталоге без вашего имени. Отменить удаление нельзя.',
  );
  static String get deleteAccount => tr('Удалить аккаунт');
  static String get deleteAccountQuestion =>
      tr('Удалить аккаунт навсегда? Отменить это нельзя.');
  static String get accountDeleted => tr('Аккаунт удалён.');
  static String get robotCheck => tr('Проверка «я не робот»');
  static String get emailExists => tr('Эта почта уже зарегистрирована.');
  static String get badCode => tr('Код неверный или устарел. Запросите новый.');
  static String get captchaFailed =>
      tr('Проверка «я не робот» не пройдена. Попробуйте ещё раз.');
  static String get mailFailed => tr(
    'Не получилось отправить письмо. Почта на сервере ещё не настроена или превышен лимит.',
  );
  static String get samePassword => tr('Новый пароль совпадает со старым.');
  static String get youAreBlocked =>
      tr('Ваш аккаунт заблокирован за нарушение правил.');
  static String get alreadyReported => tr('Вы уже жаловались на это.');
  static String get cannotBlockAdmin =>
      tr('Администратора заблокировать нельзя.');
  static String get lastAdmin =>
      tr('Это единственный администратор: сначала назначьте другого.');
  static String get complain => tr('Пожаловаться');
  static String get reportTitle => tr('Жалоба модератору');
  static String get reportNote => tr('Что не так (по желанию)');
  static String get sendReport => tr('Отправить жалобу');
  static String get reportSent => tr('Жалоба отправлена. Спасибо!');
  static String get reportsTab => tr('Жалобы');
  static String get noReports => tr('Жалоб нет.');
  static String get looksFine => tr('Всё в порядке');
  static String get reportClosed => tr('Жалоба закрыта.');
  static String get removeQuestion => tr('Убрать эту запись?');
  static String get deleteAndBlock => tr('Удалить и заблокировать');
  static String get blockedUsers => tr('Заблокированные');
  static String get offenderLogin => tr('Логин нарушителя');
  static String get block => tr('Заблокировать');
  static String get unblock => tr('Разблокировать');
  static String get blockedDone => tr('Нарушитель заблокирован.');
  static String get unblocked => tr('Разблокирован.');
  static String reason(String code) => switch (code) {
    'spam' => tr('Спам или реклама'),
    'abuse' => tr('Оскорбления или непристойное'),
    'wrong' => tr('Неверная информация'),
    _ => tr('Другое'),
  };
  static String reportKind(String kind) => switch (kind) {
    'review' => tr('Отзыв'),
    'event' => tr('Событие'),
    'photo' => tr('Фото'),
    'history' => tr('История'),
    _ => tr('Место'),
  };
  static String reportsCount(int n) =>
      pick('Жалоб: $n', 'Шикоятҳо: $n', 'Reports: $n');
  static String authorIs(String name) =>
      pick('Автор: $name', 'Муаллиф: $name', 'Author: $name');
  static String blockQuestion(String name) => pick(
    'Заблокировать «$name» и скрыть всё написанное?',
    '«$name» банд шуда, ҳама навиштаҳояш пинҳон шаванд?',
    'Block “$name” and hide everything they wrote?',
  );
  static String photosForMembers(int n) => pick(
    'Фото на проверке: $n. Войдите, чтобы увидеть и проверить их.',
    'Аксҳо дар санҷиш: $n. Барои дидан ва санҷидан ворид шавед.',
    'Photos awaiting review: $n. Sign in to see and check them.',
  );

  // История мест.
  static String get placeStory => tr('История места');
  static String get tellNews => tr('Рассказать, что нового');
  static String get whatChanged => tr('Что изменилось?');
  static String get whatChangedHint =>
      tr('Например: добавили новое меню, сделали ремонт, изменились часы');
  static String get storyPhoto => tr('Фото к истории');
  static String get storyNote => tr(
    'Запись видна сразу с пометкой «Не проверено», пока её не подтвердят другие.',
  );
  static String get storySent =>
      tr('Запись отправлена модератору на проверку.');
  static String get storyThanks => tr('Спасибо! Запись добавлена.');
  static String get noStoryYet =>
      tr('Пока ничего не рассказывали. Что здесь нового?');
  static String get storyHidden => tr('Скрыто: ждёт модератора');
  static String get storyVerified => tr('Проверено жителями');
  static String get storyToModerator =>
      tr('Запись скрыта и отправлена модератору.');
  static String get deleteStory => tr('Удалить эту запись?');
  static String get storyDeleted => tr('Запись удалена.');
  static String get storiesTitle => tr('Истории мест');
  static String get noStoriesToReview => tr('Непроверенных историй нет.');
  static String get storiesTab => tr('Истории');
  static String get noStories => tr('Историй нет.');
  static String get removeEntry => tr('Убрать');
  static String get entryRemoved => tr('Запись убрана.');

  // Обновления приложения.
  static String get updateNeeded => tr('Нужно обновить приложение');
  static String get updateFound => tr('Вышло обновление');
  static String get updateNeededText => tr(
    'Эта версия больше не поддерживается. Скачайте новую и установите поверх старой: данные сохранятся.',
  );
  static String get updateFoundText =>
      tr('Можно обновить сейчас или позже в настройках.');
  static String get updateLater => tr('Позже');
  static String get updateNow => tr('Обновить');
  static String get checkUpdates => tr('Проверить обновления');
  static String get upToDate => tr('У вас последняя версия.');
  static String get updateCheckFailed =>
      tr('Не получилось проверить обновления. Проверьте интернет.');
  static String get appUpdates => tr('Обновления приложения');
  static String get minBuildLabel => tr('Минимальная разрешённая сборка');
  static String get minBuildNote => tr(
    '1 — обновление необязательно. Например, 30 — все версии старше 1.0.30 обязаны обновиться.',
  );
  static String get minBuildRange => tr('Укажите номер сборки, например 30.');
  static String versionLine(String from, String to) =>
      pick('Версия $from → $to', 'Нусха $from → $to', 'Version $from → $to');
  static String installedVersion(String v) => pick(
    'Установлена версия $v',
    'Нусхаи насбшуда: $v',
    'Installed version $v',
  );
  static String latestVersion(String v) =>
      pick('Последний выпуск: $v', 'Нашри охирин: $v', 'Latest release: $v');
  static String minBuildTooHigh(String v) => pick(
    'Последний выпуск — $v. Сначала соберите новую версию.',
    'Нашри охирин — $v. Аввал нусхаи нав созед.',
    'The latest release is $v. Build a new version first.',
  );

  static String get cancelGoing => tr('Отменить участие');
  static String get notifyDisable => tr('Выключить');
  static String get placeType => tr('Тип места (по желанию)');
}
