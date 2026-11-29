import '../config.dart';
import '../l10n/strings.dart';

enum Category {
  food('Поесть'),
  coffee('Выпить кофе'),
  friends('Пойти с друзьями'),
  shop('Магазины'),
  service('Услуги');

  const Category(this.label);
  final String label;
}

enum PlaceKind {
  food('Еда'),
  service('Услуга'),
  goods('Товары');

  const PlaceKind(this.label);
  final String label;
}

enum PriceLevel {
  low(S.priceLow),
  medium(S.priceMedium),
  high(S.priceHigh);

  const PriceLevel(this.label);
  final String label;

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

  const Feature(this.label);
  final String label;
}

enum SourceStatus { owner, editor, user }

/// Что показывать на метке: устаревшая информация важнее источника.
enum TrustBadge { owner, editor, user, stale }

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
    required this.district,
    required this.address,
    required this.description,
    required this.status,
    this.avgPrice,
    this.checkedAt,
    this.lat,
    this.lng,
    this.hours,
    this.phone,
    this.instagram,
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
  });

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
  final String? phone, instagram;
  final bool isSmall;
  final List<String> tags;
  final Set<Feature> features;
  final List<MenuItem> menu;
  final List<String> pros, cons;
  final String? prosBasis;
  final List<Review> reviews;
  final List<ExternalNote> external;
  final Editorial? editorial;

  bool inCategory(Category c) => category == c || alsoIn.contains(c);

  PriceLevel? get priceLevel => PriceLevel.of(avgPrice);

  double? get rating => reviews.isEmpty
      ? null
      : reviews.fold(0, (sum, r) => sum + r.rating) / reviews.length;

  TrustBadge badge(DateTime now) {
    final checked = checkedAt;
    if (checked != null &&
        now.difference(checked).inDays > AppConfig.staleAfterDays) {
      return TrustBadge.stale;
    }
    return switch (status) {
      SourceStatus.owner => TrustBadge.owner,
      SourceStatus.editor => TrustBadge.editor,
      SourceStatus.user => TrustBadge.user,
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
