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

  group('repeat com lazy (lista com rolagem)', () {
    final pedidos = [
      for (var i = 0; i < 1000; i++) {'produto': 'Item $i'},
    ];
    Map<String, dynamic> lazyDoc({String direction = 'vertical'}) => {
          'type': 'sized_box',
          'data': <String, dynamic>{
            'height': 300,
            'width': 300,
            'child': {
              'type': 'repeat',
              'data': {
                'source': 'pedidos',
                'lazy': true,
                'direction': direction,
                'spacing': 8,
                'item': {
                  'type': 'sized_box',
                  'data': {'height': 40, 'width': 120, 'child': text(r'$item.produto')},
                },
              },
            },
          },
        };

    testWidgets('monta só os itens visíveis e rola', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SDWidget.fromJson(jsonEncode(lazyDoc()), viewRegistry: defaultWidget(), dataRoot: {'pedidos': pedidos}),
        ),
      ));
      expect(find.byType(ListView), findsOneWidget);
      expect(find.text('Item 0'), findsOneWidget);
      expect(find.text('Item 999'), findsNothing);
      final built = find.textContaining('Item ').evaluate().length;
      expect(built, lessThan(20), reason: 'só o que cabe em 300 px (+ cache)');

      await tester.scrollUntilVisible(find.text('Item 120'), 500, scrollable: find.byType(Scrollable).first);
      expect(find.text('Item 120'), findsOneWidget);
    });

    testWidgets('horizontal', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SDWidget.fromJson(jsonEncode(lazyDoc(direction: 'horizontal')),
              viewRegistry: defaultWidget(), dataRoot: {'pedidos': pedidos}),
        ),
      ));
      expect(tester.widget<ListView>(find.byType(ListView)).scrollDirection, Axis.horizontal);
      expect(tester.getTopLeft(find.text('Item 1')).dx - tester.getTopLeft(find.text('Item 0')).dx, 128);
    });
  });

  testWidgets('list_tile, tile e button também resolvem campos', (tester) async {
    final doc = {
      'type': 'column',
      'data': {
        'children': [
          {
            'type': 'repeat',
            'data': {
              'source': 'cardapio',
              'item': {
                'type': 'list_tile',
                'data': {'title': r'$item.title', 'subtitle': r'$item.category', 'trailing': r'R$$ $item.value'},
              },
            },
          },
          {
            'type': 'button',
            'data': {'text': r'Pagar R$$ $total'},
          },
        ],
      },
    };
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SDWidget.fromJson(jsonEncode(doc), viewRegistry: defaultWidget(), dataRoot: {
          'total': '42,00',
          'cardapio': [
            {'title': 'Café', 'category': 'Bebidas', 'value': '12,00'},
          ],
        }),
      ),
    ));
    expect(find.text('Café'), findsOneWidget);
    expect(find.text('Bebidas'), findsOneWidget);
    expect(find.text(r'R$ 12,00'), findsOneWidget);
    expect(find.text(r'Pagar R$ 42,00'), findsOneWidget);
  });
}
