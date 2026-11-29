// Демонстрационное понимание смысла: слова запроса превращаются в фильтры.
import 'models.dart';

/// Начало слова → фильтр цены.
const priceStems = {
  'недорог': PriceLevel.low,
  'дешев': PriceLevel.low,
  'бюджет': PriceLevel.low,
  'арзон': PriceLevel.low,
};

const featureStems = {
  'друз': Feature.friends,
  'компани': Feature.friends,
  'красив': Feature.interior,
  'интерьер': Feature.interior,
  'уютн': Feature.interior,
  'дет': Feature.family,
  'семь': Feature.family,
  'улиц': Feature.outdoor,
  'навынос': Feature.takeaway,
  'wifi': Feature.wifi,
  'вайфай': Feature.wifi,
};

const categoryStems = {
  'поесть': Category.food,
  'покушать': Category.food,
  'кофе': Category.coffee,
  'кахва': Category.coffee,
  'магазин': Category.shop,
  'купить': Category.shop,
  'услуг': Category.service,
};

/// Начало слова → тег, по которому ищутся блюда и товары.
const tagStems = {
  'самс': 'самса',
  'самбус': 'самса',
  'самбӯс': 'самса',
  'обед': 'обед',
  'пообедат': 'обед',
  'ужин': 'ужин',
  'плов': 'плов',
  'шашлык': 'шашлык',
  'лепешк': 'лепешка',
  'чай': 'чай',
  'орех': 'орехи',
  'сухофрукт': 'сухофрукты',
  'ремонт': 'ремонт',
  'телефон': 'телефон',
};

const nearbyStems = ['рядом', 'поблизости', 'близко'];

/// Слова, которые не участвуют в поиске.
const stopWords = {
  'с',
  'со',
  'в',
  'во',
  'на',
  'и',
  'а',
  'где',
  'куда',
  'что',
  'мне',
  'хочу',
  'можно',
  'пойти',
  'сходить',
  'вкусно',
  'вкусную',
  'вкусная',
  'вкусный',
  'но',
  'бы',
  'по',
  'для',
  'мной',
  'нами',
  'кафе',
  'место',
  'места',
  'найти',
  'к',
};
