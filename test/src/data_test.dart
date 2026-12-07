// Campos de dados ($caminho), repeat e imagem por campo — mesmas regras do kanvas.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sd_widget/sd_widget.dart';

void main() {
  group('templates', () {
    const root = {
      'user': {'name': 'Ana'},
      'preco': 10.0,
      'n': {'a': 1},
      'lista': [
        {'nome': 'A'},
        {'nome': 'B'},
      ],
    };
    final s = SDScope(root);

    test('regras iguais às do kanvas', () {
      expect(fillTemplate(r'Hello $user.name', s), 'Hello Ana');
      expect(fillTemplate(r'Hello $user.name.', s), 'Hello Ana.');
      expect(fillTemplate(r'${preco}/mês', s), '10/mês', reason: '10.0 sai sem .0');
      expect(fillTemplate(r'R$$ $preco', s), r'R$ 10');
      expect(fillTemplate(r'custa $5', s), r'custa $5');
      expect(fillTemplate(r'oi $falta!', s), 'oi !');
      expect(fillTemplate(r'oi $falta', s, keepMissing: true), r'oi $falta');
      expect(fillTemplate(r'$n', s), '{"a":1}');
      expect(fillTemplate(r'${lista.1.nome}', s), 'B');
      expect(hasFields(r'a $b'), isTrue);
      expect(hasFields(r'R$$ 10'), isFalse);
    });

    test('item e index de repeat; lista na raiz', () {
      final item = SDScope(root, {
        'item': {'nome': 'Bia'},
        'index': 3,
      });
      expect(fillTemplate(r'$item.nome #$index $user.name', item), 'Bia #3 Ana');
      final list = SDScope([
        {'nome': 'X'},
      ]);
      expect(fillTemplate(r'${0.nome}', list), 'X');
      expect(lookupPath(root, '.'), root);
    });
  });

  Map<String, dynamic> text(String t) => {
        'type': 'text',
        'data': <String, dynamic>{'text': t},
      };

  testWidgets('repeat monta um item por elemento, com item e index', (tester) async {
    final doc = {
      'type': 'repeat',
      'data': {
        'source': 'pedidos',
        'spacing': 4,
        'item': text(r'#$index $item.produto: R$$ $item.total'),
      },
    };
    await tester.pumpWidget(MaterialApp(
      home: SDWidget.fromJson(jsonEncode(doc), viewRegistry: defaultWidget(), dataRoot: {
        'pedidos': [
          {'produto': 'Fone', 'total': 249.9},
          {'produto': 'Capa', 'total': 39},
        ],
      }),
    ));
    expect(find.text(r'#0 Fone: R$ 249.9'), findsOneWidget);
    expect(find.text(r'#1 Capa: R$ 39'), findsOneWidget);
    expect(tester.widget<Column>(find.byType(Column).last).spacing, 4);
  });

  testWidgets('sem lista nos dados: repeat vazio, sem erro', (tester) async {
    final doc = {
      'type': 'repeat',
      'data': {'source': 'nada', 'item': text('x')},
    };
    await tester.pumpWidget(MaterialApp(home: SDWidget.fromJson(jsonEncode(doc), viewRegistry: defaultWidget())));
    expect(tester.takeException(), isNull);
    expect(find.text('x'), findsNothing);
  });

  testWidgets('list_builder antigo continua lendo "\$title" de item_data', (tester) async {
    final registry = defaultWidget();
    final b = JsonViewDataBuilder(registry)..fromMap(text(r'$title'), itemData: {r'$title': 'Antigo'});
    await tester.pumpWidget(MaterialApp(home: Builder(builder: b.build)));
    expect(find.text('Antigo'), findsOneWidget);
  });

  testWidgets('imagem com URL por campo', (tester) async {
    final doc = {
      'type': 'image',
      'data': {'url': r'$user.foto', 'width': 40, 'height': 40},
    };
    await tester.pumpWidget(MaterialApp(
      home: SDWidget.fromJson(jsonEncode(doc), viewRegistry: defaultWidget(), dataRoot: {
        'user': {'foto': 'https://x.test/a.png'},
      }),
    ));
    final img = tester.widget<Image>(find.byType(Image));
    expect((img.image as NetworkImage).url, 'https://x.test/a.png');
  });

  testWidgets('SDLayoutView: trocar os dados só redesenha', (tester) async {
    final layout = jsonEncode(text(r'Olá, $user.name'));
    final repo = SDLayoutRepository(fetch: (k, {etag}) async => SDLayoutFetched(layout));
    await tester.runAsync(() => repo.get('home'));
    Widget app(String name) => MaterialApp(
          home: SDLayoutView(
            repository: repo,
            layoutKey: 'home',
            registry: defaultWidget(),
            data: {
              'user': {'name': name},
            },
          ),
        );
    await tester.pumpWidget(app('Ana'));
    expect(find.text('Olá, Ana'), findsOneWidget);
    await tester.pumpWidget(app('Bia'));
    expect(find.text('Olá, Bia'), findsOneWidget);
  });
}
