import 'package:flutter/material.dart';

import 'package:sd_widget/src/core/sd_registry.dart';
import 'package:sd_widget/src/core/sd_template.dart';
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
    final itemData = args['item_data'];
    String text = args['text'];

    if (itemData is Map && itemData.containsKey(text)) {
      // Formato antigo de list_builder: o texto inteiro é a chave ("$title").
      text = '${itemData[text] ?? ''}';
    } else if (text.contains('\$')) {
      text = fillTemplate(text, SDScope(registry?.dataScopeRoot, itemData is Map ? itemData : null));
    }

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
