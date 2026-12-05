import 'package:flutter/material.dart';

import 'package:sd_widget/src/core/sd_registry.dart';
import 'package:sd_widget/src/core/sd_template.dart';
import 'package:sd_widget/src/ui/sd_data_builder.dart';
import 'package:sd_widget/src/ui/widgets/decoder.dart';
import 'package:sd_widget/src/ui/widgets/parser.dart';
import 'package:sd_widget/src/ui/widgets/sd_common.dart';

/// Frame sem auto-layout: filhos posicionados livremente com `positioned`.
class SDStack implements BaseJsonWidget {
  final Map args;
  final JsonViewDataBuilder data;

  SDStack(this.args, JsonViewRegistry registry) : data = childrenOf(args, registry);

  @override
  Widget build(BuildContext context) {
    final stack = Stack(
      alignment: decodeAlignment(args['alignment']) ?? Alignment.topLeft,
      clipBehavior: args['clip'] == false ? Clip.none : Clip.hardEdge,
      children: data.builds(context),
    );
    final w = parseDouble(args['width']);
    final h = parseDouble(args['height']);
    if (w == null && h == null) return stack;
    return SizedBox(width: w, height: h, child: stack);
  }
}

/// Filho de `stack` em posição absoluta.
class SDPositioned implements BaseJsonWidget {
  final Map args;
  final JsonViewDataBuilder data;

  SDPositioned(this.args, JsonViewRegistry registry) : data = childOf(args, registry);

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: parseDouble(args['left']),
      top: parseDouble(args['top']),
      right: parseDouble(args['right']),
      bottom: parseDouble(args['bottom']),
      width: parseDouble(args['width']),
      height: parseDouble(args['height']),
      child: data.build(context),
    );
  }
}

/// Filhos que quebram linha (auto-layout com "quebrar linha" no kanvas).
class SDWrap implements BaseJsonWidget {
  final Map args;
  final JsonViewDataBuilder data;

  SDWrap(this.args, JsonViewRegistry registry) : data = childrenOf(args, registry);

  @override
  Widget build(BuildContext context) {
    return Wrap(
      direction: args['direction'] == 'vertical' ? Axis.vertical : Axis.horizontal,
      spacing: parseDouble(args['spacing'], 0.0)!,
      runSpacing: parseDouble(args['runSpacing'], 0.0)!,
      alignment: switch (args['alignment']) {
        'center' => WrapAlignment.center,
        'end' => WrapAlignment.end,
        'spaceBetween' => WrapAlignment.spaceBetween,
        'spaceAround' => WrapAlignment.spaceAround,
        'spaceEvenly' => WrapAlignment.spaceEvenly,
        _ => WrapAlignment.start,
      },
      crossAxisAlignment: switch (args['crossAxisAlignment']) {
        'center' => WrapCrossAlignment.center,
        'end' => WrapCrossAlignment.end,
        _ => WrapCrossAlignment.start,
      },
      children: data.builds(context),
    );
  }
}

/// Repete `item` para cada elemento da lista em `source` (caminho nos dados).
/// Cada item recebe `item` e `index` em item_data (`$item.campo`, `$index`).
class SDRepeat implements BaseJsonWidget {
  final Map args;
  final JsonViewRegistry registry;

  SDRepeat(this.args, this.registry);

  @override
  Widget build(BuildContext context) {
    final parent = itemDataOf(args);
    final (_, list) = SDScope(registry.dataScopeRoot, parent).lookup('${args['source'] ?? '.'}');
    final template = args['item'];
    if (list is! List || template is! Map<String, dynamic>) return const SizedBox.shrink();

    final children = <Widget>[];
    for (var i = 0; i < list.length; i++) {
      final data = JsonViewDataBuilder(registry)..fromMap(template, itemData: {...parent, 'item': list[i], 'index': i});
      children.add(data.build(context));
    }
    final spacing = parseDouble(args['spacing'], 0.0)!;
    final cross = switch (args['crossAxisAlignment']) {
      'center' => CrossAxisAlignment.center,
      'end' => CrossAxisAlignment.end,
      'stretch' => CrossAxisAlignment.stretch,
      _ => CrossAxisAlignment.start,
    };
    return args['direction'] == 'horizontal'
        ? Row(mainAxisSize: MainAxisSize.min, spacing: spacing, crossAxisAlignment: cross, children: children)
        : Column(mainAxisSize: MainAxisSize.min, spacing: spacing, crossAxisAlignment: cross, children: children);
  }
}
