/// Campos de dados em textos e URLs: `$caminho`, `${caminho}`, `$$` = `$`.
///
/// Mesmas regras do kanvas (`kanvas_model::data`):
/// - caminho: chaves e índices separados por ponto (`user.name`, `pedidos.0.total`);
///   `.` ou vazio é o próprio dado;
/// - forma curta começa com letra ou `_` (assim `$5` é literal); começo numérico
///   só com chaves: `${0.nome}`;
/// - dentro de um `repeat`, `item` é o elemento atual e `index` a posição.
library;

/// Valor em [path] dentro de [root]; `null` se não existir.
dynamic lookupPath(dynamic root, String path) {
  final p = path.trim();
  if (p.isEmpty || p == '.') return root;
  dynamic cur = root;
  for (final seg in p.split('.')) {
    if (cur is Map) {
      if (!cur.containsKey(seg)) return null;
      cur = cur[seg];
    } else if (cur is List) {
      final i = int.tryParse(seg);
      if (i == null || i < 0 || i >= cur.length) return null;
      cur = cur[i];
    } else {
      return null;
    }
  }
  return cur;
}

/// Texto de um valor para exibição (número inteiro sem `.0`).
String displayValue(dynamic v) {
  if (v == null) return '';
  if (v is String) return v;
  if (v is double && v == v.truncateToDouble() && v.abs() < 1e15) return v.toInt().toString();
  if (v is num || v is bool) return '$v';
  return _jsonish(v);
}

String _jsonish(dynamic v) {
  if (v is Map) return '{${v.entries.map((e) => '"${e.key}":${_jsonish(e.value)}').join(',')}}';
  if (v is List) return '[${v.map(_jsonish).join(',')}]';
  if (v is String) return '"$v"';
  return displayValue(v);
}

/// Contexto de dados: o dado da tela e o `item_data` do nó (itens de repeat).
class SDScope {
  final dynamic root;
  final Map? itemData;

  const SDScope(this.root, [this.itemData]);

  /// `(achou, valor)`: um campo pode existir com valor `null`.
  (bool, dynamic) lookup(String path) {
    final p = path.trim();
    final dot = p.indexOf('.');
    final head = dot < 0 ? p : p.substring(0, dot);
    final rest = dot < 0 ? '' : p.substring(dot + 1);
    final items = itemData;
    if (items != null) {
      if (head == 'item' && items.containsKey('item')) {
        final v = lookupPath(items['item'], rest);
        return (v != null || rest.isEmpty, v);
      }
      if (head == 'index' && rest.isEmpty && items.containsKey('index')) {
        return (true, items['index']);
      }
    }
    final v = lookupPath(root, p);
    return (v != null, v);
  }
}

bool _isSeg(int c) => (c >= 0x30 && c <= 0x39) || (c >= 0x41 && c <= 0x5a) || (c >= 0x61 && c <= 0x7a) || c == 0x5f;
bool _isStart(int c) => (c >= 0x41 && c <= 0x5a) || (c >= 0x61 && c <= 0x7a) || c == 0x5f;

/// Tem algum `$campo`?
bool hasFields(String t) {
  var found = false;
  _scan(t, (_) {}, (path, raw) => found = true);
  return found;
}

/// Preenche os campos de [t]. Campo ausente some, ou fica como está com [keepMissing].
String fillTemplate(String t, SDScope scope, {bool keepMissing = false}) {
  final out = StringBuffer();
  _scan(t, out.write, (path, raw) {
    final (ok, v) = scope.lookup(path);
    if (ok) {
      out.write(displayValue(v));
    } else if (keepMissing) {
      out.write(raw);
    }
  });
  return out.toString();
}

void _scan(String t, void Function(String) lit, void Function(String path, String raw) field) {
  var i = 0;
  var litStart = 0;
  final n = t.length;
  while (i < n) {
    if (t.codeUnitAt(i) != 0x24) {
      i++;
      continue;
    }
    // `$$` → `$`
    if (i + 1 < n && t.codeUnitAt(i + 1) == 0x24) {
      lit(t.substring(litStart, i + 1));
      i += 2;
      litStart = i;
      continue;
    }
    // `${caminho}`
    if (i + 1 < n && t.codeUnitAt(i + 1) == 0x7b) {
      final end = t.indexOf('}', i + 2);
      if (end > 0 && t.substring(i + 2, end).trim().isNotEmpty) {
        lit(t.substring(litStart, i));
        field(t.substring(i + 2, end).trim(), t.substring(i, end + 1));
        i = end + 1;
        litStart = i;
        continue;
      }
      i++;
      continue;
    }
    // `$caminho`
    final start = i + 1;
    if (start >= n || !_isStart(t.codeUnitAt(start))) {
      i++;
      continue;
    }
    var j = start;
    while (true) {
      while (j < n && _isSeg(t.codeUnitAt(j))) {
        j++;
      }
      if (j + 1 < n && t.codeUnitAt(j) == 0x2e && _isSeg(t.codeUnitAt(j + 1))) {
        j++;
      } else {
        break;
      }
    }
    lit(t.substring(litStart, i));
    field(t.substring(start, j), t.substring(i, j));
    i = j;
    litStart = i;
  }
  lit(t.substring(litStart));
}
