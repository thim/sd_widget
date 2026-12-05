/// Tema da tela: cores `{"token": nome}` resolvidas pelo modo (claro, escuro…).
///
/// A raiz exportada pelo kanvas pode trazer:
/// ```json
/// "theme": { "default": "claro", "modes": { "claro": {"cor/primaria": "#8A3FFC"}, "escuro": {...} } }
/// ```
/// O modo vem do app (`themeMode`); se não existir no tema, vale `default`.
library;

/// Modos disponíveis no tema de um documento SDUI já decodificado.
List<String> themeModes(dynamic doc) {
  final modes = doc is Map && doc['theme'] is Map ? doc['theme']['modes'] : null;
  return modes is Map ? modes.keys.map((k) => '$k').toList() : const [];
}

/// Troca cada `{"token": nome}` pelo valor do modo escolhido. Documentos sem
/// tema voltam como estão; token sem valor vira `null` (o widget usa o padrão).
dynamic resolveTheme(dynamic doc, {String? mode}) {
  if (doc is! Map) return doc;
  final theme = doc['theme'];
  final modes = theme is Map ? theme['modes'] : null;
  if (modes is! Map || modes.isEmpty) return doc;
  final chosen = mode != null && modes[mode] is Map ? mode : theme['default'];
  final values = modes[chosen] is Map ? modes[chosen] as Map : modes.values.first as Map;

  dynamic walk(dynamic v) {
    if (v is Map) {
      if (v.length == 1 && v['token'] is String) return values[v['token']];
      return v.map<String, dynamic>((k, x) => MapEntry('$k', walk(x)));
    }
    if (v is List) return v.map(walk).toList();
    return v;
  }

  return walk(doc);
}
