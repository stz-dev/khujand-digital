import '../config.dart';
import '../l10n/lang.dart';

enum Category {
  food('Поесть'),
  coffee('Выпить кофе'),
  friends('Пойти с друзьями'),
  shop('Магазины'),
  service('Услуги'),
  space('Учёба и коворкинги');

  const Category(this.ru);

  /// Русское название: им же пользуется поиск.
  final String ru;
  String get label => tr(ru);
}

enum PlaceKind {
  food('Еда'),
  service('Услуга'),
  goods('Товары');

  const PlaceKind(this.ru);

  /// Русское название: им же пользуется поиск.
  final String ru;
  String get label => tr(ru);
}

enum PriceLevel {
  low('Недорого'),
  medium('Средне'),
  high('Дорого');

  const PriceLevel(this.ru);
  final String ru;
  String get label => tr(ru);

  static PriceLevel? of(int? price) {
    if (price == null) return null;
    if (price <= AppConfig.cheapUpTo) return low;
    if (price <= AppConfig.mediumUpTo) return medium;
    return high;
  }
}

enum Feature {
  friends('Для компании'),
  interior('Красивый интерьер'),
  family('С детьми'),
  outdoor('Места на улице'),
  takeaway('Навынос'),
  wifi('Wi-Fi');

  const Feature(this.ru);

  /// Русское название: им же пользуется поиск.
  final String ru;
  String get label => tr(ru);
}

enum SourceStatus { owner, editor, partial, unverified, user, osm }

/// Что показывать на метке: устаревшая информация важнее источника.
enum TrustBadge {
  owner,
  editor,
  team,
  partial,
  unverified,
  user,
  osm,
  stale,
  fresh,
}

/// Отметки проверки командой (по номеру карточки) и дата выгрузки OSM.
/// Заполняются при загрузке мест; ставятся только в админ-панели.
abstract final class TeamChecks {
  static Map<String, DateTime> dates = const {};
  static DateTime? osmDate;
}

class MenuItem {
  const MenuItem(this.name, this.price);
  final String name;
  final int price;
}

class Hours {
  const Hours(this.openMinute, this.closeMinute);
  final int openMinute;
  final int closeMinute;

  bool isOpenAt(DateTime local) {
    final now = local.hour * 60 + local.minute;
    // Закрытие меньше открытия — работает после полуночи.
    if (closeMinute <= openMinute) {
      return now >= openMinute || now < closeMinute;
    }
    return now >= openMinute && now < closeMinute;
  }

  static String _format(int m) =>
      '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

  String get label => '${_format(openMinute)}–${_format(closeMinute)}';
}

class Review {
  const Review(this.rating, this.text, this.date);
  final int rating;
  final String text;
  final DateTime date;
}

class ExternalNote {
  const ExternalNote(this.summary, this.sourceName, this.date, {this.url});
  final String summary;
  final String sourceName;
  final DateTime date;
  final String? url;
}

class Editorial {
  const Editorial(this.text, this.date, this.sources);
  final String text;
  final DateTime date;
  final List<String> sources;
}

class Place {
  const Place({
    required this.id,
    required this.name,
    required this.category,
    required this.kind,
    required this.typeLabel,
    this.district = '',
    this.address = '',
    this.description = '',
    required this.status,
    this.avgPrice,
    this.checkedAt,
    this.lat,
    this.lng,
    this.hours,
    this.phone,
    this.instagram,
    this.telegram,
    this.tiktok,
    this.whatsapp,
    this.website,
    this.isSmall = false,
    this.addedAt,
    this.tags = const [],
    this.features = const {},
    this.alsoIn = const {},
    this.menu = const [],
    this.pros = const [],
    this.cons = const [],
    this.prosBasis,
    this.reviews = const [],
    this.external = const [],
    this.editorial,
    this.openingHours,
    this.isDemo = false,
    this.art,
    this.photo,
    this.sources = const [],
    this.addressNote,
    this.phoneNote,
    this.rowId,
    this.authorId,
    this.replaces,
    this.verified = true,
    this.verifiedHow,
  });

  /// Курируемая карточка: только переданные сведения, остальное неизвестно.
  factory Place.fromCurated(Map<String, dynamic> json) {
    final category = Category.values.byName(json['category'] as String);
    List<String> strings(String key) => [
      for (final v in (json[key] as List? ?? const [])) v as String,
    ];
    return Place(
      id: json['id'] as String,
      name: json['name'] as String,
      category: category,
      alsoIn: {for (final c in strings('alsoIn')) Category.values.byName(c)},
      kind: category == Category.space ? PlaceKind.service : PlaceKind.food,
      typeLabel: json['typeLabel'] as String,
      description: json['description'] as String,
      status: SourceStatus.values.byName(json['source'] as String),
      art: json['art'] as String?,
      instagram: json['instagram'] as String?,
      phone: json['phone'] as String?,
      phoneNote: json['phoneNote'] as String?,
      address: json['address'] as String? ?? '',
      addressNote: json['addressNote'] as String?,
      sources: strings('sources'),
      tags: strings('tags'),
      features: {for (final f in strings('features')) Feature.values.byName(f)},
    );
  }

  /// Запись из выгрузки OpenStreetMap: только то, что там есть.
  factory Place.fromOsm(Map<String, dynamic> json) => Place(
    id: json['id'] as String,
    name: json['name'] as String,
    category: Category.values.byName(json['category'] as String),
    alsoIn: {
      for (final c in (json['alsoIn'] as List? ?? const []))
        Category.values.byName(c as String),
    },
    kind: PlaceKind.values.byName(json['kind'] as String),
    typeLabel: json['typeLabel'] as String,
    address: json['address'] as String? ?? '',
    description: json['description'] as String? ?? '',
    status: SourceStatus.osm,
    sources: [
      for (final s in (json['sources'] as List? ?? const [])) s as String,
    ],
    lat: (json['lat'] as num).toDouble(),
    lng: (json['lng'] as num).toDouble(),
    phone: json['phone'] as String?,
    instagram: json['instagram'] as String?,
    telegram: json['telegram'] as String?,
    tiktok: json['tiktok'] as String?,
    whatsapp: json['whatsapp'] as String?,
    website: json['website'] as String?,
    openingHours: json['openingHours'] as String?,
    tags: [for (final t in (json['tags'] as List? ?? const [])) t as String],
    features: {
      for (final f in (json['features'] as List? ?? const []))
        Feature.values.byName(f as String),
    },
  );

  final String id, name, typeLabel, district, address, description;
  final Category category;
  final Set<Category> alsoIn;
  final PlaceKind kind;
  final SourceStatus status;
  final int? avgPrice;
  final DateTime? checkedAt, addedAt;
  final double? lat, lng;

  /// Только подтверждённые часы. Неподтверждённые не заносятся.
  final Hours? hours;
  final String? phone, instagram, telegram, tiktok, whatsapp, website;
  final bool isSmall;
  final List<String> tags;
  final Set<Feature> features;
  final List<MenuItem> menu;
  final List<String> pros, cons;
  final String? prosBasis;
  final List<Review> reviews;
  final List<ExternalNote> external;
  final Editorial? editorial;

  /// Часы из открытого источника как есть. Не подтверждены.
  final String? openingHours;

  /// Вымышленный пример для показа возможностей.
  final bool isDemo;

  /// Имя тематической иллюстрации и адрес загруженного фото.
  final String? art, photo;
  final List<String> sources;
  final String? addressNote, phoneNote;

  /// false: добавлено жителем и ещё не подтверждено людьми.
  final bool verified;

  /// Кто подтвердил новое место: 'team' (команда) или 'people' (голоса).
  final String? verifiedHow;

  /// Дата проверки командой из админ-панели, если была.
  DateTime? get teamCheckedAt => TeamChecks.dates[id];

  /// Заявка жителя: номер, автор и карточка, которую она исправляет.
  final String? rowId, authorId, replaces;

  /// Одобренная правка заменяет прежнюю карточку и сохраняет её ссылку,
  /// иллюстрацию и слова поиска.
  Place revisedBy(Place u) => Place(
    id: id,
    name: u.name,
    category: u.category,
    alsoIn: alsoIn,
    kind: category == u.category ? kind : u.kind,
    // Выбранный жителем тип важнее прежнего.
    typeLabel: category == u.category && u.typeLabel == u.category.ru
        ? typeLabel
        : u.typeLabel,
    district: district,
    address: u.address.isEmpty ? address : u.address,
    description: u.description.isEmpty ? description : u.description,
    status: u.status,
    lat: u.lat ?? lat,
    lng: u.lng ?? lng,
    phone: u.phone ?? phone,
    instagram: u.instagram ?? instagram,
    telegram: u.telegram ?? telegram,
    tiktok: u.tiktok ?? tiktok,
    whatsapp: u.whatsapp ?? whatsapp,
    website: u.website ?? website,
    hours: hours,
    openingHours: openingHours,
    avgPrice: avgPrice,
    menu: menu,
    tags: tags,
    features: features,
    art: art,
    photo: u.photo ?? photo,
    sources: sources,
    addressNote: u.address.isEmpty || u.address == address ? addressNote : null,
    phoneNote: u.phone == null || u.phone == phone ? phoneNote : null,
    rowId: u.rowId,
    authorId: u.authorId,
    verified: u.verified,
    isSmall: isSmall,
  );

  bool inCategory(Category c) => category == c || alsoIn.contains(c);

  PriceLevel? get priceLevel => PriceLevel.of(avgPrice);

  double? get rating => reviews.isEmpty
      ? null
      : reviews.fold(0, (sum, r) => sum + r.rating) / reviews.length;

  TrustBadge badge(DateTime now) {
    final team = teamCheckedAt;
    if (team != null) {
      return now.difference(team).inDays > AppConfig.staleAfterDays
          ? TrustBadge.stale
          : TrustBadge.team;
    }
    if (!verified) return TrustBadge.fresh;
    if (verifiedHow == 'team') return TrustBadge.team;
    final checked = checkedAt;
    if (checked != null &&
        now.difference(checked).inDays > AppConfig.staleAfterDays) {
      return TrustBadge.stale;
    }
    return switch (status) {
      SourceStatus.owner => TrustBadge.owner,
      SourceStatus.editor => TrustBadge.editor,
      SourceStatus.partial => TrustBadge.partial,
      SourceStatus.unverified => TrustBadge.unverified,
      SourceStatus.user => TrustBadge.user,
      SourceStatus.osm => TrustBadge.osm,
    };
  }
}

class Collection {
  const Collection(this.title, this.reason, this.placeIds);
  final String title;
  final String reason;
  final List<String> placeIds;
}

String formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
