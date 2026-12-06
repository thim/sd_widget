// Testes do contrato SDUI v1 com o kanvas (https://github.com/thim/kanvas).
//
// Os exemplos em test/contract/sdui/v1 são copiados do kanvas por
// tool/sync_contract.sh. Exemplos "current" precisam renderizar aqui sem erro;
// os "planned" usam recursos da fase 1 e ficam pulados até o contrato marcar
// esses recursos como implementados.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sd_widget/sd_widget.dart';

const _dir = 'test/contract/sdui/v1/fixtures';

/// Percorre todos os nós de um documento SDUI (raiz única ou lista).
void _walk(dynamic node, void Function(String type, Map data) visit) {
  if (node is List) {
    for (final n in node) {
      _walk(n, visit);
    }
    return;
  }
  if (node is! Map || node['type'] is! String) return;
  final data = (node['data'] as Map?) ?? const {};
  visit(node['type'] as String, data);
  for (final e in data.entries) {
    // Ações também têm "type", mas não são nós de UI.
    if (e.key == 'action') continue;
    final v = e.value;
    if (v is Map && v['type'] is String) _walk(v, visit);
    if (v is List) _walk(v, visit);
  }
}

/// Dados de exemplo da tela (`meta.sample`), se houver.
dynamic _sample(dynamic doc) => doc is Map && doc['meta'] is Map ? doc['meta']['sample'] : null;

/// Textos que precisam aparecer na tela, já com os campos preenchidos pelos
/// dados de exemplo (`meta.sample`), e quantos SVGs são desenhados — inclusive
/// em cada item de `repeat`.
(List<String>, int) _expected(dynamic doc) {
  final sample = _sample(doc);
  final out = <String>[];
  var svgs = 0;
  void add(dynamic v, Map? items) {
    if (v is! String || v.isEmpty) return;
    if (items != null && items.containsKey(v)) return; // formato antigo de list_builder
    if (v.startsWith(r'$') && !hasFields(v)) return;
    final text = hasFields(v) ? fillTemplate(v, SDScope(sample, items)) : v;
    if (text.isNotEmpty) out.add(text);
  }

  void visit(dynamic node, Map? items) {
    if (node is List) {
      for (final n in node) {
        visit(n, items);
      }
      return;
    }
    if (node is! Map || node['type'] is! String) return;
    final type = node['type'] as String;
    final data = (node['data'] as Map?) ?? const {};
    switch (type) {
      case 'text':
      case 'button':
        add(data['text'], items);
      case 'list_tile':
        add(data['title'], items);
        add(data['subtitle'], items);
        add(data['trailing'], items);
      case 'tile':
        svgs++;
        add(data['title'], items);
        add(data['subtitle'], items);
      case 'svg':
        svgs++;
      case 'repeat':
        final (_, list) = SDScope(sample, items).lookup('${data['source'] ?? '.'}');
        if (list is List) {
          for (var i = 0; i < list.length; i++) {
            visit(data['item'], {...?items, 'item': list[i], 'index': i});
          }
        }
        return;
    }
    for (final e in data.entries) {
      if (e.key == 'action') continue;
      final v = e.value;
      if (v is Map && v['type'] is String) visit(v, items);
      if (v is List) visit(v, items);
    }
  }

  visit(doc, null);
  return (out, svgs);
}

void main() {
  final manifest = jsonDecode(File('$_dir/manifest.json').readAsStringSync()) as Map<String, dynamic>;
  final fixtures = (manifest['fixtures'] as List).cast<Map<String, dynamic>>();

  test('manifesto da versão 1 com exemplos existentes', () {
    expect(manifest['version'], 1);
    expect(fixtures, isNotEmpty);
    for (final f in fixtures) {
      expect(File('$_dir/${f['file']}').existsSync(), isTrue, reason: f['file'] as String);
    }
  });

  for (final f in fixtures) {
    final file = f['file'] as String;
    final planned = f['status'] == 'planned';
    final requires = (f['requires'] as List).cast<String>();
    final name = planned ? '$file — PLANEJADO, aguarda: ${requires.join(', ')}' : '$file — ${f['title']}';

    testWidgets(name, skip: planned, (tester) async {
      final source = File('$_dir/$file').readAsStringSync();
      final doc = jsonDecode(source);
      final registry = defaultWidget();
      // Dados de exemplo exportados pelo kanvas fazem o papel dos dados do app.
      registry.dataRoot = _sample(doc);

      // Todo tipo usado tem builder registrado.
      final types = <String>{};
      _walk(doc, (type, _) => types.add(type));
      for (final t in types) {
        expect(registry.supports(t), isTrue, reason: 'tipo "$t" não registrado');
      }
      expect(types, (f['types'] as List).cast<String>().toSet(), reason: 'manifesto desatualizado');

      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: SDWidget.fromJson(source, viewRegistry: registry)),
      ));
      await tester.pump();

      expect(tester.takeException(), isNull);
      // Erros de construção viram SizedBox.shrink silenciosamente; conferir o
      // conteúdo garante que cada nó realmente chegou na tela.
      final (texts, svgs) = _expected(doc);
      for (final t in texts) {
        expect(find.text(t), findsWidgets, reason: 'texto "$t" não renderizou');
      }
      expect(find.byType(SvgPicture), findsNWidgets(svgs));
    });
  }
}
