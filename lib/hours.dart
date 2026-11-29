// Разбор поля opening_hours из OpenStreetMap (простые формы записи).
const _days = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
final _rule = RegExp(
  r'^((?:(?:Mo|Tu|We|Th|Fr|Sa|Su|PH)(?:\s*-\s*(?:Mo|Tu|We|Th|Fr|Sa|Su))?\s*,?\s*)*)(.*)$',
);
final _range = RegExp(
  r'^(\d{1,2}):(\d\d)\s*(AM|PM)?\s*-\s*(\d{1,2}):(\d\d)\s*(AM|PM)?$',
);

int _minutes(String hour, String minute, String? half) {
  var h = int.parse(hour);
  if (half != null) h = h % 12 + (half == 'PM' ? 12 : 0);
  return h * 60 + int.parse(minute);
}

/// true или false; null — запись непонятна. [day]: 0 = понедельник.
bool? openAt(String spec, int day, int minute) {
  if (spec.trim() == '24/7') return true;
  var result = false;
  var understood = false;
  for (final raw in spec.split(';')) {
    if (raw.trim().isEmpty) continue;
    final match = _rule.firstMatch(raw.trim())!;
    final items = match[1]!
        .split(',')
        .map((d) => d.trim())
        .where((d) => d.isNotEmpty)
        .toList();
    final weekdays = items.where((d) => d != 'PH').toList();
    if (items.isNotEmpty && weekdays.isEmpty) continue; // только праздники
    final applies =
        weekdays.isEmpty ||
        weekdays.any((item) {
          final parts = item.split('-');
          final from = _days.indexOf(parts.first.trim());
          final to = _days.indexOf(parts.last.trim());
          return from <= to
              ? day >= from && day <= to
              : day >= from || day <= to;
        });
    final times = match[2]!.trim();
    var open = false;
    if (!RegExp(r'^(off|closed)$', caseSensitive: false).hasMatch(times)) {
      for (final part in times.split(',')) {
        final t = _range.firstMatch(part.trim());
        if (t == null) return null;
        final start = _minutes(t[1]!, t[2]!, t[3]);
        final end = _minutes(t[4]!, t[5]!, t[6]);
        open |= end <= start
            ? minute >= start || minute < end
            : minute >= start && minute < end;
      }
    }
    understood = true;
    if (applies) result = open;
  }
  return understood ? result : null;
}
