import 'package:flutter/material.dart';

import 'package:sd_widget/src/core/sd_registry.dart';
import 'package:sd_widget/src/ui/sd_data_builder.dart';
import 'package:sd_widget/src/ui/widgets/decoder.dart';
import 'package:sd_widget/src/ui/widgets/parser.dart';
import 'package:sd_widget/src/ui/widgets/sd_common.dart';

class SDText implements BaseJsonWidget {
  final Map args;
  final JsonViewRegistry? registry;

  SDText(this.args, [this.registry]);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // Sem `text` o nó é inválido: não desenha (como antes).
    if (args['text'] == null) return const SizedBox.shrink();
    final text = resolveText(args['text'], args, registry);

    final base = decodeTextStyle(textTheme, args['style']) ?? const TextStyle();

    return Text(
      text,
      textAlign: decodeTextAlign(args['textAlign']),
      maxLines: parseInt(args['maxLines']),
      overflow: decodeTextOverflow(args['overflow']),
      style: base.copyWith(
        color: decodeColor(args['color']),
        fontSize: parseDouble(args['fontSize']),
        fontWeight: decodeFontWeight(args['fontWeight']),
        fontFamily: args['fontFamily'] as String?,
        height: parseDouble(args['height']),
      ),
    );
  }
}
