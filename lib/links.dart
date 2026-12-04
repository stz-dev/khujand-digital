/// Адрес экрана из имени маршрута или из ссылки сайта проекта:
/// `/khujand-digital/place/?id=x` открывает то же, что `/place/x`.
Uri appUri(String name) {
  final uri = Uri.parse(name);
  final parts = [
    for (final part in uri.pathSegments)
      if (part.isNotEmpty) part,
  ];
  final fromSite = parts.firstOrNull == 'khujand-digital';
  if (fromSite) parts.removeAt(0);
  var query = uri.queryParameters;
  if (fromSite && parts.length == 1 && parts.first == 'place') {
    final id = query['id'];
    if (id != null) {
      parts.add(id);
      query = const {};
    }
  }
  return Uri(
    path: '/${parts.join('/')}',
    queryParameters: query.isEmpty ? null : query,
  );
}
